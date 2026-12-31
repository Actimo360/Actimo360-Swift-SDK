#if canImport(UIKit)
import UIKit

final class ErrorView: UIView {

    init(message: String, action: String? = nil, onAction: @escaping @MainActor () -> Void = {}) {
        super.init(frame: .zero)

        let messageLabel = UILabel()
        messageLabel.text = localized(message)
        messageLabel.font = .preferredFont(forTextStyle: .body)
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [messageLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        if let action {
            let button = UIButton(type: .system, primaryAction: UIAction(title: localized(action)) { _ in onAction() })
            stack.addArrangedSubview(button)
        }

        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -24),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Not used")
    }

    private func localized(_ key: String) -> String {
        Bundle.module.localizedString(forKey: key, value: nil, table: nil)
    }
}
#endif
