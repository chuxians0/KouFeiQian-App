import Foundation
import Compression

struct ParsedBillEntry {
    var amount: Double; var isIncome: Bool; var date: Date
    var note: String; var category: String; var uniqueID: String
}

/// 解析支付宝 CSV / 微信 XLSX 账单（按官方表头）。
enum BillFileParser {
    static func parse(data: Data, filename: String) -> (channel: String, entries: [ParsedBillEntry]) {
        if filename.lowercased().hasSuffix(".xlsx") {
            return ("微信", parseRows(xlsxRows(data: data)))
        }
        let gbk = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: gbk) ?? ""
        let channel = text.contains("支付宝") || filename.contains("alipay") ? "支付宝" : "微信"
        let rows = text.split(separator: "\n").map { splitCSV(String($0)) }
        return (channel, parseRows(rows))
    }

    private static func parseRows(_ rows: [[String]]) -> [ParsedBillEntry] {
        guard let headerIdx = rows.firstIndex(where: { $0.contains("交易时间") && $0.contains(where: { $0.contains("金额") }) }) else { return [] }
        let header = rows[headerIdx]
        func col(_ names: [String]) -> Int? { header.firstIndex { h in names.contains { h.contains($0) } } }
        guard let timeC = col(["交易时间"]), let kindC = col(["收/支"]),
              let amountC = col(["金额"]) else { return [] }
        let noteC = col(["商品说明", "商品", "交易对方"])
        let catC = col(["交易分类", "交易类型"])
        let idC = col(["交易单号", "交易订单号", "商户单号"])
        let fmt = DateFormatter(); fmt.dateFormat = "yyyy-MM-dd HH:mm:ss"
        fmt.locale = Locale(identifier: "zh_CN")
        var out: [ParsedBillEntry] = []
        for row in rows[(headerIdx + 1)...] {
            guard row.count > max(timeC, kindC, amountC) else { continue }
            let kind = row[kindC].trimmingCharacters(in: .whitespaces)
            guard kind == "收入" || kind == "支出" else { continue } // 中性/不计收支跳过
            let amountText = row[amountC].filter { $0.isNumber || $0 == "." }
            guard let amount = Double(amountText), amount > 0,
                  let date = fmt.date(from: row[timeC].trimmingCharacters(in: .whitespaces)) else { continue }
            let note = noteC.flatMap { row.indices.contains($0) ? row[$0] : nil } ?? ""
            let cat = catC.flatMap { row.indices.contains($0) ? row[$0] : nil } ?? "账单导入"
            let uid = idC.flatMap { row.indices.contains($0) ? row[$0] : nil } ?? ""
            out.append(ParsedBillEntry(amount: amount, isIncome: kind == "收入", date: date,
                                       note: note, category: cat.isEmpty ? "账单导入" : cat,
                                       uniqueID: uid.isEmpty ? "\(date.timeIntervalSince1970)-\(amount)-\(note)" : uid))
        }
        return out
    }

    private static func splitCSV(_ line: String) -> [String] {
        var fields: [String] = []; var cur = ""; var inQuotes = false
        for ch in line {
            if ch == "\"" { inQuotes.toggle() }
            else if ch == "," && !inQuotes { fields.append(cur); cur = "" }
            else { cur.append(ch) }
        }
        fields.append(cur)
        return fields.map { $0.trimmingCharacters(in: .whitespaces) }
    }

    // MARK: - 最小 XLSX 读取（解 zip + 解析 sharedStrings/sheet XML）
    private static func xlsxRows(data: Data) -> [[String]] {
        let files = unzip(data)
        var shared: [String] = []
        if let ss = files["xl/sharedStrings.xml"], let xml = String(data: ss, encoding: .utf8) {
            for si in xml.components(separatedBy: "<si>").dropFirst() {
                let texts = si.components(separatedBy: "<t").dropFirst().compactMap { part -> String? in
                    guard let gt = part.firstIndex(of: ">"),
                          let end = part.range(of: "</t>") else { return nil }
                    return unescape(String(part[part.index(after: gt)..<end.lowerBound]))
                }
                shared.append(texts.joined())
            }
        }
        guard let sheetKey = files.keys.first(where: { $0.hasPrefix("xl/worksheets/sheet") }),
              let sheet = files[sheetKey],
              let xml = String(data: sheet, encoding: .utf8) else { return [] }
        var rows: [[String]] = []
        for rowPart in xml.components(separatedBy: "<row").dropFirst() {
            var cells: [Int: String] = [:]
            for cell in rowPart.components(separatedBy: "<c ").dropFirst() {
                guard let refEnd = cell.range(of: "\""),
                      let ref = cell[..<refEnd.lowerBound].split(separator: "\"").last else { continue }
                let colLetters = ref.prefix { $0.isLetter }
                var col = 0
                for ch in colLetters { col = col * 26 + Int(ch.asciiValue! - 64) }
                col -= 1
                let isShared = cell.prefix(80).contains("t=\"s\"")
                guard let vStart = cell.range(of: "<v>"), let vEnd = cell.range(of: "</v>") else {
                    if let tStart = cell.range(of: "<t>"), let tEnd = cell.range(of: "</t>") {
                        cells[col] = unescape(String(cell[tStart.upperBound..<tEnd.lowerBound]))
                    }
                    continue
                }
                let raw = String(cell[vStart.upperBound..<vEnd.lowerBound])
                if isShared, let idx = Int(raw), shared.indices.contains(idx) {
                    cells[col] = shared[idx]
                } else { cells[col] = raw }
            }
            if let maxCol = cells.keys.max() {
                rows.append((0...maxCol).map { cells[$0] ?? "" })
            }
        }
        return rows
    }

    private static func unescape(_ s: String) -> String {
        s.replacingOccurrences(of: "&lt;", with: "<")
         .replacingOccurrences(of: "&gt;", with: ">")
         .replacingOccurrences(of: "&quot;", with: "\"")
         .replacingOccurrences(of: "&amp;", with: "&")
    }

    private static func unzip(_ data: Data) -> [String: Data] {
        var out: [String: Data] = [:]
        let bytes = [UInt8](data)
        func u16(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i + 1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i + 2) << 16 }
        var i = 0
        while i + 30 < bytes.count {
            guard u32(i) == 0x04034b50 else { break }
            let method = u16(i + 8)
            let compSize = u32(i + 18)
            let nameLen = u16(i + 26), extraLen = u16(i + 28)
            let nameStart = i + 30
            let name = String(bytes: bytes[nameStart..<(nameStart + nameLen)], encoding: .utf8) ?? ""
            let dataStart = nameStart + nameLen + extraLen
            guard dataStart + compSize <= bytes.count else { break }
            let comp = Data(bytes[dataStart..<(dataStart + compSize)])
            if method == 0 { out[name] = comp }
            else if method == 8, let inflated = inflate(comp) { out[name] = inflated }
            i = dataStart + compSize
        }
        return out
    }

    private static func inflate(_ data: Data) -> Data? {
        let capacity = max(data.count * 20, 65536)
        var dst = Data(count: capacity)
        let written = dst.withUnsafeMutableBytes { dstPtr in
            data.withUnsafeBytes { srcPtr in
                compression_decode_buffer(
                    dstPtr.bindMemory(to: UInt8.self).baseAddress!, capacity,
                    srcPtr.bindMemory(to: UInt8.self).baseAddress!, data.count,
                    nil, COMPRESSION_ZLIB)
            }
        }
        guard written > 0 else { return nil }
        return dst.prefix(written)
    }
}
