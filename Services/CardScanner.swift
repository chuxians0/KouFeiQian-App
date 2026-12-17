import SwiftUI
import Vision
import VisionKit

/// 银行卡扫描：文档相机拍卡面，Vision OCR 识别卡号，按卡号前6位识别银行。
struct CardScannerView: UIViewControllerRepresentable {
    var onResult: (String, String) -> Void  // 卡号, 银行名
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let vc = VNDocumentCameraViewController()
        vc.delegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: VNDocumentCameraViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: CardScannerView
        init(_ parent: CardScannerView) { self.parent = parent }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            guard scan.pageCount > 0 else { parent.dismiss(); return }
            let image = scan.imageOfPage(at: 0)
            parent.dismiss()
            recognize(image)
        }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.dismiss()
        }

        private func recognize(_ image: UIImage) {
            guard let cg = image.cgImage else { return }
            let request = VNRecognizeTextRequest { [parent] req, _ in
                let texts = (req.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                // 逐行找卡号：只取同一行内 >=4 位的数字组拼接，
                // 避免把电话银行等其他行的数字拼进卡号。
                var candidates: [String] = []
                for line in texts {
                    if line.contains("电话") || line.contains("955") || line.contains("www") { continue }
                    let digits = line.filter { $0.isNumber || $0 == " " }
                    let groups = digits.split(separator: " ").map(String.init).filter { $0.count >= 4 }
                    let joined = groups.joined()
                    if (15...19).contains(joined.count) { candidates.append(joined) }
                }
                // 优先 Luhn 校验通过且最长的
                let number = candidates.filter { Self.luhnValid($0) }.max(by: { $0.count < $1.count })
                    ?? candidates.max(by: { $0.count < $1.count })
                if let number {
                    var bank = Self.bankName(for: number)
                    if bank.isEmpty { bank = Self.bankNameFromText(texts.joined(separator: " ")) }
                    DispatchQueue.main.async { parent.onResult(number, bank) }
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            try? VNImageRequestHandler(cgImage: cg).perform([request])
        }

        static func luhnValid(_ number: String) -> Bool {
            var sum = 0
            for (i, ch) in number.reversed().enumerated() {
                guard var d = ch.wholeNumberValue else { return false }
                if i % 2 == 1 { d *= 2; if d > 9 { d -= 9 } }
                sum += d
            }
            return sum % 10 == 0
        }

        static func bankNameFromText(_ text: String) -> String {
            for name in ["工商银行", "农业银行", "建设银行", "中国银行", "交通银行", "招商银行",
                         "兴业银行", "中信银行", "民生银行", "光大银行", "平安银行", "广发银行",
                         "华夏银行", "邮储银行", "浦发银行"] where text.contains(name) {
                return name
            }
            if text.contains("icbc") { return "工商银行" }
            return ""
        }

        static func bankName(for number: String) -> String {
            let bin6 = String(number.prefix(6))
            let map: [String: String] = [
                "621225": "工商银行", "622202": "工商银行", "622203": "工商银行", "621226": "工商银行",
                "622848": "农业银行", "622849": "农业银行", "621282": "农业银行",
                "621700": "建设银行", "622700": "建设银行", "621081": "建设银行",
                "621660": "中国银行", "621661": "中国银行", "622752": "中国银行",
                "622262": "交通银行", "622260": "交通银行", "621717": "交通银行",
                "622588": "招商银行", "621485": "招商银行", "622575": "招商银行",
                "621691": "兴业银行", "622908": "兴业银行",
                "621771": "中信银行", "622689": "中信银行",
                "622622": "民生银行",
                "622666": "光大银行", "621492": "光大银行",
                "622155": "平安银行", "621626": "平安银行",
                "622568": "广发银行", "621462": "广发银行",
                "622630": "华夏银行", "621222": "华夏银行",
                "622188": "邮储银行", "621799": "邮储银行", "621098": "邮储银行",
                "622521": "浦发银行", "621792": "浦发银行",
            ]
            return map[bin6] ?? ""
        }
    }
}
