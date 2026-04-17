import UIKit
import Combine

final class ScannerViewController: UIViewController {

    private let viewModel = ScannerViewModel(
        api: ProductAPIService(),
        repository: ScanHistoryRepository(
            context: PersistenceController.shared.container.viewContext)
    )

    private let captureController = QRCaptureViewController()
    private var cancellables = Set<AnyCancellable>()

    private let reticleView = UIView()
    private let hintLabel = PaddingLabel()
    private let cardContainer = UIView()
    private var currentCard: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Strings.Scanner.title
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .black

        embedCaptureController()
        installOverlay()
        bindViewModel()
    }

    private func embedCaptureController() {
        captureController.delegate = self
        addChild(captureController)
        view.addSubview(captureController.view)
        captureController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            captureController.view.topAnchor.constraint(equalTo: view.topAnchor),
            captureController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            captureController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            captureController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        captureController.didMove(toParent: self)
        captureController.view.isAccessibilityElement = true
        captureController.view.accessibilityLabel = Strings.Scanner.cameraLabel
        captureController.view.accessibilityHint = Strings.Scanner.cameraHint
    }

    private func installOverlay() {
        reticleView.layer.borderWidth = 3
        reticleView.layer.borderColor =
            UIColor.white.withAlphaComponent(0.9).cgColor
        reticleView.layer.cornerRadius = 24
        reticleView.layer.shadowColor = UIColor.black.cgColor
        reticleView.layer.shadowOpacity = 0.4
        reticleView.layer.shadowRadius = 10
        reticleView.translatesAutoresizingMaskIntoConstraints = false
        reticleView.isAccessibilityElement = false
        view.addSubview(reticleView)

        hintLabel.text = Strings.Scanner.reticleHint
        hintLabel.font = .systemFont(ofSize: 13, weight: .medium)
        hintLabel.textColor = .white
        hintLabel.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        hintLabel.textAlignment = .center
        hintLabel.layer.cornerRadius = 14
        hintLabel.clipsToBounds = true
        hintLabel.insets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.isAccessibilityElement = false
        view.addSubview(hintLabel)

        cardContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cardContainer)

        NSLayoutConstraint.activate([
            reticleView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            reticleView.centerYAnchor.constraint(
                equalTo: view.centerYAnchor, constant: -60),
            reticleView.widthAnchor.constraint(equalToConstant: 240),
            reticleView.heightAnchor.constraint(equalToConstant: 240),

            hintLabel.centerXAnchor.constraint(equalTo: reticleView.centerXAnchor),
            hintLabel.topAnchor.constraint(
                equalTo: reticleView.bottomAnchor, constant: 16),

            cardContainer.leadingAnchor.constraint(
                equalTo: view.leadingAnchor, constant: 16),
            cardContainer.trailingAnchor.constraint(
                equalTo: view.trailingAnchor, constant: -16),
            cardContainer.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
        ])
    }

    private func bindViewModel() {
        viewModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] state in self?.render(state: state) }
            .store(in: &cancellables)
    }

    private func render(state: ScannerViewModel.State) {
        currentCard?.removeFromSuperview()
        currentCard = nil

        let card: UIView?
        switch state {
        case .idle:
            card = nil

        case .loading(let code):
            card = LoadingCardView(code: code)

        case .success(let product):
            let c = SuccessCardView(product: product)
            c.tapAction = { [weak self] in self?.showDetail(for: product) }
            card = c

        case .failure(let message, let code):
            let c = FailureCardView(message: message, code: code)
            c.retryAction = { [weak self] in
                self?.viewModel.reset()
                self?.captureController.resume()
            }
            card = c
        }

        guard let card else { return }
        card.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(card)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: cardContainer.topAnchor),
            card.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor),
            card.bottomAnchor.constraint(equalTo: cardContainer.bottomAnchor),
        ])
        currentCard = card
    }

    private func showDetail(for product: Product) {
        let detail = ProductDetailViewController(product: product) {
            [weak self] in
            self?.viewModel.reset()
            self?.captureController.resume()
        }
        navigationController?.pushViewController(detail, animated: true)
    }
}

extension ScannerViewController: QRCaptureDelegate {
    func qrCapture(_ controller: QRCaptureViewController, didScan code: String) {
        viewModel.handleScannedCode(code)
    }
}

private final class LoadingCardView: UIView {
    init(code: String) {
        super.init(frame: .zero)

        let blur = UIVisualEffectView(
            effect: UIBlurEffect(style: .systemUltraThinMaterial))
        blur.translatesAutoresizingMaskIntoConstraints = false
        blur.layer.cornerRadius = 16
        blur.clipsToBounds = true
        blur.isUserInteractionEnabled = false
        addSubview(blur)

        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.startAnimating()

        let title = UILabel()
        title.text = Strings.Scanner.verifying
        title.font = .preferredFont(forTextStyle: .headline)

        let sub = UILabel()
        sub.text = code
        sub.font = .preferredFont(forTextStyle: .caption1)
        sub.textColor = .secondaryLabel
        sub.lineBreakMode = .byTruncatingTail

        let vstack = UIStackView(arrangedSubviews: [title, sub])
        vstack.axis = .vertical
        vstack.spacing = 2

        let hstack = UIStackView(arrangedSubviews: [spinner, vstack])
        hstack.axis = .horizontal
        hstack.spacing = 14
        hstack.alignment = .center
        hstack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hstack)

        NSLayoutConstraint.activate([
            blur.topAnchor.constraint(equalTo: topAnchor),
            blur.leadingAnchor.constraint(equalTo: leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: trailingAnchor),
            blur.bottomAnchor.constraint(equalTo: bottomAnchor),

            hstack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            hstack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            hstack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            hstack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])

        isAccessibilityElement = true
        accessibilityLabel =
            Strings.Scanner.verifyingCodeAccessibility(code)
    }
    required init?(coder: NSCoder) { fatalError() }
}

private final class SuccessCardView: UIControl {

    var tapAction: (() -> Void)?

    init(product: Product) {
        super.init(frame: .zero)

        let isGenuine = product.status == .genuine

        let blur = UIVisualEffectView(
            effect: UIBlurEffect(style: .systemUltraThinMaterial))
        blur.translatesAutoresizingMaskIntoConstraints = false
        blur.layer.cornerRadius = 16
        blur.clipsToBounds = true
        blur.isUserInteractionEnabled = false
        addSubview(blur)

        let icon = UIImageView(
            image: UIImage(systemName: isGenuine
                           ? "checkmark.seal.fill"
                           : "exclamationmark.triangle.fill"))
        icon.preferredSymbolConfiguration =
            UIImage.SymbolConfiguration(pointSize: 34)
        icon.tintColor = isGenuine ? .systemGreen : .systemOrange
        icon.isAccessibilityElement = false
        icon.setContentHuggingPriority(.required, for: .horizontal)

        let title = UILabel()
        title.text = product.name
        title.font = .preferredFont(forTextStyle: .headline)
        title.lineBreakMode = .byTruncatingTail

        let sub = UILabel()
        sub.text = product.brand ?? product.status.displayName
        sub.font = .preferredFont(forTextStyle: .caption1)
        sub.textColor = .secondaryLabel
        sub.lineBreakMode = .byTruncatingTail

        let vstack = UIStackView(arrangedSubviews: [title, sub])
        vstack.axis = .vertical
        vstack.spacing = 2

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = .secondaryLabel
        chevron.isAccessibilityElement = false
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let hstack = UIStackView(arrangedSubviews: [icon, vstack, chevron])
        hstack.axis = .horizontal
        hstack.spacing = 14
        hstack.alignment = .center
        hstack.translatesAutoresizingMaskIntoConstraints = false
        hstack.isUserInteractionEnabled = false
        addSubview(hstack)

        NSLayoutConstraint.activate([
            blur.topAnchor.constraint(equalTo: topAnchor),
            blur.leadingAnchor.constraint(equalTo: leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: trailingAnchor),
            blur.bottomAnchor.constraint(equalTo: bottomAnchor),

            hstack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            hstack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            hstack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            hstack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])

        addTarget(self, action: #selector(didTap), for: .touchUpInside)

        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = Strings.Scanner.successCardAccessibility(
            status: product.status.displayName,
            name: product.name)
    }

    required init?(coder: NSCoder) { fatalError() }

    @objc private func didTap() { tapAction?() }
}

private final class FailureCardView: UIView {

    var retryAction: (() -> Void)?

    init(message: String, code: String) {
        super.init(frame: .zero)

        let blur = UIVisualEffectView(
            effect: UIBlurEffect(style: .systemUltraThinMaterial))
        blur.translatesAutoresizingMaskIntoConstraints = false
        blur.layer.cornerRadius = 16
        blur.clipsToBounds = true
        addSubview(blur)

        let headerIcon = UIImageView(
            image: UIImage(systemName: "xmark.octagon.fill"))
        headerIcon.tintColor = .systemRed
        headerIcon.setContentHuggingPriority(.required, for: .horizontal)

        let header = UILabel()
        header.text = Strings.Scanner.verificationFailed
        header.font = .preferredFont(forTextStyle: .headline)
        header.textColor = .systemRed

        let headerRow = UIStackView(arrangedSubviews: [headerIcon, header])
        headerRow.axis = .horizontal
        headerRow.spacing = 6
        headerRow.alignment = .center

        let msg = UILabel()
        msg.text = message
        msg.font = .preferredFont(forTextStyle: .subheadline)
        msg.numberOfLines = 0

        let codeLabel = UILabel()
        codeLabel.text = Strings.Scanner.codePrefix(code)
        codeLabel.font = .preferredFont(forTextStyle: .caption1)
        codeLabel.textColor = .secondaryLabel
        codeLabel.lineBreakMode = .byTruncatingTail

        var config = UIButton.Configuration.borderedProminent()
        config.title = Strings.Scanner.scanAgain
        config.baseBackgroundColor = .systemRed
        let button = UIButton(configuration: config)
        button.addAction(
            UIAction { [weak self] _ in self?.retryAction?() },
            for: .touchUpInside)

        let vstack = UIStackView(
            arrangedSubviews: [headerRow, msg, codeLabel, button])
        vstack.axis = .vertical
        vstack.spacing = 8
        vstack.alignment = .leading
        vstack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(vstack)

        NSLayoutConstraint.activate([
            blur.topAnchor.constraint(equalTo: topAnchor),
            blur.leadingAnchor.constraint(equalTo: leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: trailingAnchor),
            blur.bottomAnchor.constraint(equalTo: bottomAnchor),

            vstack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            vstack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            vstack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            vstack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }
}

final class PaddingLabel: UILabel {
    var insets: UIEdgeInsets = .zero {
        didSet { invalidateIntrinsicContentSize() }
    }
    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }
    override var intrinsicContentSize: CGSize {
        let s = super.intrinsicContentSize
        return CGSize(width: s.width + insets.left + insets.right,
                      height: s.height + insets.top + insets.bottom)
    }
}
