import SwiftUI
import SwiftData

/// 银行卡钱包：储蓄卡 / 信用卡 / 微信 / 支付宝（参考图 v3）。
struct WalletView: View {
    @Query(sort: \BankCardItem.createdAt) private var cards: [BankCardItem]
    @State private var showingAddCard = false
    @State private var selectedCard: BankCardItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("我的银行卡").font(.largeTitle.bold())
                    Spacer()
                    Button {
                        showingAddCard = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 30))
                    }
                }
                if cards.isEmpty {
                    Text("还没有银行卡，点右上角加号添加")
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 40)
                }
                ForEach(cards) { card in
                    BankCardView(card: card)
                        .onTapGesture { selectedCard = card }
                }
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lock.shield")
                    Text("完整卡号只加密保存在你手机里，不上传服务器；平时只显示尾号，查看完整卡号要先过面容 ID。")
                        .font(.subheadline)
                }
                .foregroundStyle(.blue)
                .padding(16)
                .background(Color.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 110)
        }
        .sheet(isPresented: $showingAddCard) { AddBankCardView() }
        .sheet(item: $selectedCard) { card in BankCardDetailView(card: card) }
    }
}

/// 添加银行卡：完整卡号只进 Keychain，数据库只存尾号。
struct AddBankCardView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var bankName = ""
    @State private var kind = "debit"
    @State private var cardNumber = ""
    @State private var holderName = ""
    @State private var repaymentDay = 8
    @State private var showingScanner = false

    private var digits: String { cardNumber.filter(\.isNumber) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        showingScanner = true
                    } label: {
                        Label("扫描银行卡自动填充", systemImage: "camera.viewfinder")
                    }
                }
                Section("常用银行") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(["工商银行", "农业银行", "建设银行", "中国银行", "交通银行", "招商银行", "邮储银行", "浦发银行"], id: \.self) { bank in
                                Button { bankName = bank } label: {
                                    VStack(spacing: 6) {
                                        ServiceIconView(name: bank, size: 52)
                                        Text(bank).font(.caption).foregroundStyle(.primary)
                                    }.frame(width: 72)
                                }.buttonStyle(.plain)
                            }
                        }.padding(.vertical, 4)
                    }
                }
                Section("银行卡") {
                    HStack(spacing: 12) {
                        ServiceIconView(name: bankName.isEmpty ? "银行卡" : bankName, size: 44)
                        TextField("银行，如：招商银行", text: $bankName)
                    }
                    Picker("类型", selection: $kind) {
                        Text("储蓄卡").tag("debit")
                        Text("信用卡").tag("credit")
                    }
                    TextField("完整卡号", text: $cardNumber)
                        .keyboardType(.numberPad)
                    TextField("持卡人", text: $holderName)
                    if kind == "credit" {
                        Stepper("还款日：每月 \(repaymentDay) 日", value: $repaymentDay, in: 1...28)
                    }
                }
                Section {
                    Text("完整卡号只加密保存在你手机的 Keychain 里，查看时要过面容 ID；不要填支付密码和卡背面安全码。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("添加银行卡")
            .sheet(isPresented: $showingScanner) {
                CardScannerView { number, bank in
                    cardNumber = number
                    if !bank.isEmpty { bankName = bank }
                }
                .ignoresSafeArea()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(bankName.isEmpty || digits.count < 12)
                }
            }
        }
    }

    private func save() {
        let card = BankCardItem(
            bankName: bankName,
            kind: kind,
            last4: String(digits.suffix(4)),
            holderName: holderName,
            repaymentDay: kind == "credit" ? repaymentDay : nil
        )
        context.insert(card)
        _ = KeychainStore.saveCardNumber(digits, forCardID: card.cardID)
        if kind == "credit" {
            NotificationService.requestAuthorization()
            NotificationService.scheduleRepaymentReminder(bankName: bankName, repaymentDay: repaymentDay)
        }
        dismiss()
    }
}

/// 卡详情：面容 ID 查看完整卡号。
struct BankCardDetailView: View {
    let card: BankCardItem
    @State private var fullNumber: String?
    @State private var revealFailed = false
    @Query private var subscriptions: [SubscriptionItem]
    @Query private var allCards: [BankCardItem]
    @Environment(\.modelContext) private var context
    @State private var migrated = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            BankCardView(card: card)
            if let fullNumber {
                Text("完整卡号").font(.subheadline).foregroundStyle(.secondary)
                Text(fullNumber)
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .textSelection(.enabled)
            } else {
                Button {
                    if let number = KeychainStore.loadCardNumber(forCardID: card.cardID) {
                        fullNumber = number
                    } else {
                        revealFailed = true
                    }
                } label: {
                    Label("面容 ID 查看完整卡号", systemImage: "faceid")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                }
                if revealFailed {
                    Text("没有读到完整卡号：示例卡没有存真实卡号，自己添加的卡验证后可查看。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            let mine = subscriptions.filter { $0.paymentLabel.contains(card.last4) && !card.last4.isEmpty }
            if !mine.isEmpty {
                Text("这张卡扣的订阅（\(mine.count) 个）").font(.headline)
                ForEach(mine) { sub in
                    HStack { ServiceIconView(name: sub.name, size: 36); Text(sub.name)
                        Spacer(); Text("¥\(sub.amount, specifier: "%.0f")") }
                }
                ForEach(allCards.filter { $0.cardID != card.cardID }) { other in
                    Button("一键迁移到 \(other.bankName) 尾号\(other.last4)") {
                        mine.forEach { $0.paymentLabel = "\(other.bankName) · 尾号\(other.last4)" }
                        try? context.save()
                        migrated = true
                    }.buttonStyle(.bordered)
                }
                if migrated { Text("迁移完成").foregroundStyle(.green) }
            }
            Spacer()
        }
        .padding(20)
        .presentationDetents([.medium, .large])
    }
}

struct BankCardView: View {
    let card: BankCardItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                ServiceIconView(name: card.bankName, size: 40)
                Text(card.bankName).font(.title3.bold())
                Spacer()
                Text(kindText)
                    .font(.subheadline.bold())
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(.white.opacity(0.25), in: Capsule())
            }
            HStack(spacing: 14) {
                MetalChipView()
                Image(systemName: "wave.3.right").font(.title3.bold()).opacity(0.9)
                Spacer()
            }
            .padding(.top, 18)
            Text(card.maskedNumber)
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .padding(.top, 16)
            HStack {
                Text(card.holderName)
                Spacer()
                if let day = card.repaymentDay {
                    Text("还款日 每月\(day)日")
                }
                UnionPayLogoView()
            }
            .font(.subheadline)
            .padding(.top, 16)
        }
        .foregroundStyle(.white)
        .padding(22)
        .background(
            LinearGradient(colors: Theme.bankColors(card.bankName),
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 26)
        )
        .aspectRatio(1.586, contentMode: .fit)
        .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
    }

    private var kindText: String {
        switch card.kind {
        case "credit": return "信用卡"
        case "wechat": return "微信支付"
        case "alipay": return "支付宝"
        default: return "储蓄卡"
        }
    }
}


/// 真实金属芯片：金色渐变 + 触点刻线。
struct MetalChipView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.85, blue: 0.45),
                                              Color(red: 0.85, green: 0.62, blue: 0.22),
                                              Color(red: 0.99, green: 0.90, blue: 0.58)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            Canvas { ctx, size in
                let line = Color(red: 0.55, green: 0.38, blue: 0.10).opacity(0.85)
                var p = Path()
                let w = size.width, h = size.height
                p.move(to: CGPoint(x: 0, y: h * 0.32)); p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.32))
                p.move(to: CGPoint(x: 0, y: h * 0.68)); p.addLine(to: CGPoint(x: w * 0.34, y: h * 0.68))
                p.move(to: CGPoint(x: w, y: h * 0.32)); p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.32))
                p.move(to: CGPoint(x: w, y: h * 0.68)); p.addLine(to: CGPoint(x: w * 0.66, y: h * 0.68))
                p.addRoundedRect(in: CGRect(x: w * 0.34, y: h * 0.22, width: w * 0.32, height: h * 0.56),
                                 cornerSize: CGSize(width: 4, height: 4))
                ctx.stroke(p, with: .color(line), lineWidth: 1.4)
            }
        }
        .frame(width: 48, height: 36)
        .overlay(RoundedRectangle(cornerRadius: 7)
            .stroke(Color(red: 0.6, green: 0.42, blue: 0.12), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
    }
}

/// 银联标识：红蓝绿三色斜条。
struct UnionPayLogoView: View {
    var body: some View {
        HStack(spacing: 5) {
            ZStack {
                stripe(Color(red: 0.85, green: 0.05, blue: 0.12), x: -9)
                stripe(Color(red: 0.0, green: 0.25, blue: 0.62), x: 0)
                stripe(Color(red: 0.0, green: 0.55, blue: 0.35), x: 9)
            }
            .frame(width: 34, height: 22)
            Text("UnionPay").font(.system(size: 13, weight: .bold, design: .rounded)).italic()
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 6))
        .foregroundStyle(Color(red: 0.0, green: 0.25, blue: 0.62))
    }
    private func stripe(_ color: Color, x: CGFloat) -> some View {
        Parallelogram().fill(color).frame(width: 13, height: 22).offset(x: x)
    }
}

struct Parallelogram: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let skew = rect.width * 0.45
        p.move(to: CGPoint(x: rect.minX + skew, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - skew, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
