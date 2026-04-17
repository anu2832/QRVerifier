import UIKit

final class ProductDetailViewController: UIViewController {

    private let product: Product
    private let onDismiss: () -> Void

    private var imageTask: URLSessionDataTask?

    init(product: Product, onDismiss: @escaping () -> Void) {
        self.product = product
        self.onDismiss = onDismiss
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit { imageTask?.cancel() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Strings.Detail.title
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = 20
        content.alignment = .fill
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            content.topAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.topAnchor, constant: 16),
            content.leadingAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(
                equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -16),
            content.widthAnchor.constraint(
                equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32),
        ])

        content.addArrangedSubview(makeStatusBanner())
        content.addArrangedSubview(makeHeroImage())
        content.addArrangedSubview(makeDetails())
        if let ingredients = product.ingredients {
            content.addArrangedSubview(makeIngredients(text: ingredients))
        }
        content.addArrangedSubview(makeActionButton())
    }

    private func makeStatusBanner() -> UIView {
        let isGenuine = product.status == .genuine

        let container = UIView()
        container.backgroundColor = (isGenuine
                                     ? UIColor.systemGreen
                                     : UIColor.systemOrange)
            .withAlphaComponent(0.12)
        container.layer.cornerRadius = 14
        container.translatesAutoresizingMaskIntoConstraints = false

        let icon = UIImageView(
            image: UIImage(systemName: isGenuine
                           ? "checkmark.seal.fill"
                           : "exclamationmark.triangle.fill"))
        icon.preferredSymbolConfiguration =
            UIImage.SymbolConfiguration(pointSize: 28)
        icon.tintColor = isGenuine ? .systemGreen : .systemOrange
        icon.isAccessibilityElement = false
        icon.setContentHuggingPriority(.required, for: .horizontal)

        let title = UILabel()
        title.text = isGenuine ? Strings.Status.genuine : Strings.Status.unverified
        title.font = .preferredFont(forTextStyle: .headline)

        let desc = UILabel()
        desc.text = isGenuine
            ? Strings.Detail.genuineDescription
            : Strings.Detail.unverifiedDescription
        desc.font = .preferredFont(forTextStyle: .caption1)
        desc.textColor = .secondaryLabel
        desc.numberOfLines = 0

        let vstack = UIStackView(arrangedSubviews: [title, desc])
        vstack.axis = .vertical
        vstack.spacing = 4

        let hstack = UIStackView(arrangedSubviews: [icon, vstack])
        hstack.axis = .horizontal
        hstack.spacing = 12
        hstack.alignment = .center
        hstack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(hstack)

        NSLayoutConstraint.activate([
            hstack.topAnchor.constraint(
                equalTo: container.topAnchor, constant: 16),
            hstack.leadingAnchor.constraint(
                equalTo: container.leadingAnchor, constant: 16),
            hstack.trailingAnchor.constraint(
                equalTo: container.trailingAnchor, constant: -16),
            hstack.bottomAnchor.constraint(
                equalTo: container.bottomAnchor, constant: -16),
        ])

        container.isAccessibilityElement = true
        container.accessibilityLabel =
            Strings.Detail.statusAccessibility(product.status.displayName)
        return container
    }

    private func makeHeroImage() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.heightAnchor.constraint(equalToConstant: 220).isActive = true

        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 16
        imageView.backgroundColor =
            UIColor.secondaryLabel.withAlphaComponent(0.10)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(imageView)

        let placeholder = UIImageView(image: UIImage(systemName: "cube.box.fill"))
        placeholder.tintColor = .secondaryLabel
        placeholder.contentMode = .center
        placeholder.preferredSymbolConfiguration =
            UIImage.SymbolConfiguration(pointSize: 48)
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        placeholder.isAccessibilityElement = false
        container.addSubview(placeholder)

        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: container.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: container.bottomAnchor),

            placeholder.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            placeholder.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])

        if let url = product.imageURL {
            let spinner = UIActivityIndicatorView(style: .medium)
            spinner.startAnimating()
            spinner.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(spinner)
            NSLayoutConstraint.activate([
                spinner.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                spinner.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            ])

            imageTask = URLSession.shared.dataTask(with: url) {
                [weak imageView, weak placeholder, weak spinner] data, _, _ in
                guard let data, let image = UIImage(data: data) else {
                    DispatchQueue.main.async { spinner?.removeFromSuperview() }
                    return
                }
                DispatchQueue.main.async {
                    imageView?.image = image
                    placeholder?.isHidden = true
                    spinner?.removeFromSuperview()
                }
            }
            imageTask?.resume()
        }

        return container
    }

    private func makeDetails() -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14

        let nameLabel = UILabel()
        nameLabel.text = product.name
        nameLabel.font = .preferredFont(forTextStyle: .title2)
        nameLabel.numberOfLines = 0
        stack.addArrangedSubview(nameLabel)

        if let brand = product.brand {
            stack.addArrangedSubview(row(title: Strings.Detail.brand, value: brand))
        }
        if let category = product.category {
            stack.addArrangedSubview(row(title: Strings.Detail.category, value: category))
        }
        if let quantity = product.quantity {
            stack.addArrangedSubview(row(title: Strings.Detail.quantity, value: quantity))
        }
        if let grade = product.nutritionGrade {
            stack.addArrangedSubview(nutritionGradeRow(grade: grade))
        }
        stack.addArrangedSubview(row(title: Strings.Detail.code, value: product.id))

        return stack
    }

    private func row(title: String, value: String) -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.textColor = .secondaryLabel
        titleLabel.font = .preferredFont(forTextStyle: .subheadline)
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let valueLabel = UILabel()
        valueLabel.text = value
        valueLabel.font = .preferredFont(forTextStyle: .subheadline)
        valueLabel.numberOfLines = 3
        valueLabel.textAlignment = .right

        let h = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        h.axis = .horizontal
        h.spacing = 8
        h.alignment = .firstBaseline
        return h
    }

    private func nutritionGradeRow(grade: String) -> UIView {
        let titleLabel = UILabel()
        titleLabel.text = Strings.Detail.nutriScore
        titleLabel.textColor = .secondaryLabel
        titleLabel.font = .preferredFont(forTextStyle: .subheadline)

        let pill = PaddingLabel()
        pill.text = grade.uppercased()
        pill.font = .systemFont(ofSize: 11, weight: .bold)
        pill.textColor = .white
        pill.textAlignment = .center
        pill.backgroundColor = color(forNutritionGrade: grade)
        pill.layer.cornerRadius = 10
        pill.clipsToBounds = true
        pill.insets = UIEdgeInsets(top: 4, left: 10, bottom: 4, right: 10)
        pill.setContentHuggingPriority(.required, for: .horizontal)

        let h = UIStackView(arrangedSubviews: [titleLabel, pill])
        h.axis = .horizontal
        h.spacing = 8
        h.alignment = .center
        return h
    }

    private func color(forNutritionGrade grade: String) -> UIColor {
        switch grade.lowercased() {
        case "a": return .systemGreen
        case "b": return UIColor(red: 0.55, green: 0.76, blue: 0.29, alpha: 1)
        case "c": return .systemYellow
        case "d": return .systemOrange
        case "e": return .systemRed
        default:  return .systemGray
        }
    }

    private func makeIngredients(text: String) -> UIView {
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true

        let header = UILabel()
        header.text = Strings.Detail.ingredients
        header.font = .preferredFont(forTextStyle: .headline)

        let body = UILabel()
        body.text = text
        body.font = .preferredFont(forTextStyle: .body)
        body.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [divider, header, body])
        stack.axis = .vertical
        stack.spacing = 6
        return stack
    }

    private func makeActionButton() -> UIView {
        var config = UIButton.Configuration.borderedProminent()
        config.title = Strings.Detail.scanAnother
        config.image = UIImage(systemName: "qrcode.viewfinder")
        config.imagePadding = 8
        config.buttonSize = .large

        let button = UIButton(configuration: config)
        button.addAction(UIAction { [weak self] _ in
            self?.onDismiss()
            self?.navigationController?.popViewController(animated: true)
        }, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(
            greaterThanOrEqualToConstant: 50).isActive = true
        return button
    }
}
