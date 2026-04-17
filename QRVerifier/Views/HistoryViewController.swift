import UIKit
import CoreData

enum StatusFilter: Int, CaseIterable {
    case all, genuine, unverified

    var displayName: String {
        switch self {
        case .all:        return Strings.History.filterAll
        case .genuine:    return Strings.History.filterGenuine
        case .unverified: return Strings.History.filterUnverified
        }
    }
}

final class HistoryViewController: UIViewController {

    private let context: NSManagedObjectContext
    private var fetchedResultsController: NSFetchedResultsController<ScanEntry>!

    private let searchController =
        UISearchController(searchResultsController: nil)
    private let segmented = UISegmentedControl(
        items: StatusFilter.allCases.map { $0.displayName })
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyView = ContentPlaceholderView()

    private var searchText: String = ""
    private var statusFilter: StatusFilter = .all

    init(context: NSManagedObjectContext =
         PersistenceController.shared.container.viewContext) {
        self.context = context
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Strings.History.title
        view.backgroundColor = .systemBackground

        setupSearch()
        setupSegmented()
        setupTableView()
        setupEmptyView()
        setupToolbar()

        configureFetchedResultsController()
        refresh()
    }

    private func setupSearch() {
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = Strings.History.searchPlaceholder
        searchController.searchResultsUpdater = self
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
    }

    private func setupSegmented() {
        segmented.selectedSegmentIndex = 0
        segmented.addTarget(self, action: #selector(filterChanged),
                            for: .valueChanged)
        segmented.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(segmented)
        NSLayoutConstraint.activate([
            segmented.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            segmented.leadingAnchor.constraint(
                equalTo: view.leadingAnchor, constant: 16),
            segmented.trailingAnchor.constraint(
                equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(HistoryCell.self,
                           forCellReuseIdentifier: HistoryCell.reuseID)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 72
        tableView.separatorInset = UIEdgeInsets(
            top: 0, left: 16, bottom: 0, right: 16)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(
                equalTo: segmented.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func setupEmptyView() {
        emptyView.translatesAutoresizingMaskIntoConstraints = false
        emptyView.isHidden = true
        view.addSubview(emptyView)
        NSLayoutConstraint.activate([
            emptyView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyView.leadingAnchor.constraint(
                greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            emptyView.trailingAnchor.constraint(
                lessThanOrEqualTo: view.trailingAnchor, constant: -24),
        ])
    }

    private func setupToolbar() {
        let button = UIBarButtonItem(
            image: UIImage(systemName: "trash"),
            style: .plain,
            target: self,
            action: #selector(clearAllTapped)
        )
        button.tintColor = .systemRed
        button.accessibilityLabel = Strings.History.clearAllAccessibility
        navigationItem.rightBarButtonItem = button
    }

    private func configureFetchedResultsController() {
        let request: NSFetchRequest<ScanEntry> = ScanEntry.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \ScanEntry.scannedAt, ascending: false)
        ]
        fetchedResultsController = NSFetchedResultsController(
            fetchRequest: request,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        fetchedResultsController.delegate = self
    }

    private func refresh() {
        var predicates: [NSPredicate] = []

        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            predicates.append(NSPredicate(
                format: "code CONTAINS[cd] %@ OR productName CONTAINS[cd] %@ OR brand CONTAINS[cd] %@",
                trimmed, trimmed, trimmed))
        }
        switch statusFilter {
        case .all: break
        case .genuine:
            predicates.append(NSPredicate(format: "isVerified == YES"))
        case .unverified:
            predicates.append(NSPredicate(format: "isVerified == NO"))
        }

        fetchedResultsController.fetchRequest.predicate = predicates.isEmpty
            ? nil
            : NSCompoundPredicate(andPredicateWithSubpredicates: predicates)

        do {
            try fetchedResultsController.performFetch()
            tableView.reloadData()
            updateEmptyState()
        } catch {
        }
    }

    private func updateEmptyState() {
        let count = fetchedResultsController.fetchedObjects?.count ?? 0
        let hasResults = count > 0
        tableView.isHidden = !hasResults
        emptyView.isHidden = hasResults
        navigationItem.rightBarButtonItem?.isEnabled = hasResults

        if !hasResults {
            if searchText.isEmpty && statusFilter == .all {
                emptyView.configure(
                    systemImage: "qrcode",
                    title: Strings.History.emptyTitle,
                    message: Strings.History.emptyMessage
                )
            } else {
                let message = searchText.isEmpty
                    ? Strings.History.noResultsFilter
                    : Strings.History.noResultsSearch(searchText)
                emptyView.configure(
                    systemImage: "magnifyingglass",
                    title: Strings.History.noResultsTitle,
                    message: message
                )
            }
        }
    }

    @objc private func filterChanged() {
        statusFilter = StatusFilter(rawValue: segmented.selectedSegmentIndex)
            ?? .all
        refresh()
    }

    @objc private func clearAllTapped() {
        let alert = UIAlertController(
            title: Strings.History.clearConfirmTitle,
            message: nil,
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(
            title: Strings.History.clearAll,
            style: .destructive
        ) { [weak self] _ in self?.clearAll() })
        alert.addAction(UIAlertAction(title: Strings.Common.cancel, style: .cancel))
        if let pop = alert.popoverPresentationController {
            pop.barButtonItem = navigationItem.rightBarButtonItem
        }
        present(alert, animated: true)
    }

    private func clearAll() {
        fetchedResultsController.fetchedObjects?.forEach(context.delete)
        try? context.save()
    }
}

extension HistoryViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView,
                   numberOfRowsInSection section: Int) -> Int {
        fetchedResultsController.sections?[section].numberOfObjects ?? 0
    }

    func tableView(_ tableView: UITableView,
                   cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: HistoryCell.reuseID,
            for: indexPath) as! HistoryCell
        let entry = fetchedResultsController.object(at: indexPath)
        cell.configure(with: entry)
        return cell
    }

    func tableView(_ tableView: UITableView,
                   commit editingStyle: UITableViewCell.EditingStyle,
                   forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let entry = fetchedResultsController.object(at: indexPath)
        context.delete(entry)
        try? context.save()
    }
}

extension HistoryViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        searchText = searchController.searchBar.text ?? ""
        refresh()
    }
}

extension HistoryViewController: NSFetchedResultsControllerDelegate {

    func controllerWillChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        tableView.beginUpdates()
    }

    func controller(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>,
        didChange anObject: Any,
        at indexPath: IndexPath?,
        for type: NSFetchedResultsChangeType,
        newIndexPath: IndexPath?
    ) {
        switch type {
        case .insert:
            if let newIndexPath {
                tableView.insertRows(at: [newIndexPath], with: .automatic)
            }
        case .delete:
            if let indexPath {
                tableView.deleteRows(at: [indexPath], with: .automatic)
            }
        case .update:
            if let indexPath {
                tableView.reloadRows(at: [indexPath], with: .automatic)
            }
        case .move:
            if let indexPath {
                tableView.deleteRows(at: [indexPath], with: .automatic)
            }
            if let newIndexPath {
                tableView.insertRows(at: [newIndexPath], with: .automatic)
            }
        @unknown default:
            break
        }
    }

    func controllerDidChangeContent(
        _ controller: NSFetchedResultsController<NSFetchRequestResult>
    ) {
        tableView.endUpdates()
        updateEmptyState()
    }
}

final class HistoryCell: UITableViewCell {
    static let reuseID = "HistoryCell"

    private let thumbnail = UIImageView()
    private let titleLabel = UILabel()
    private let brandLabel = UILabel()
    private let codeLabel = UILabel()
    private let dateLabel = UILabel()
    private let statusBadge = PaddingLabel()

    private var imageTask: URLSessionDataTask?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupViews() {
        thumbnail.layer.cornerRadius = 8
        thumbnail.clipsToBounds = true
        thumbnail.backgroundColor =
            UIColor.secondaryLabel.withAlphaComponent(0.10)
        thumbnail.translatesAutoresizingMaskIntoConstraints = false
        thumbnail.widthAnchor.constraint(equalToConstant: 44).isActive = true
        thumbnail.heightAnchor.constraint(equalToConstant: 44).isActive = true

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.lineBreakMode = .byTruncatingTail

        brandLabel.font = .preferredFont(forTextStyle: .caption1)
        brandLabel.textColor = .secondaryLabel
        brandLabel.lineBreakMode = .byTruncatingTail

        codeLabel.font = .preferredFont(forTextStyle: .caption2)
        codeLabel.textColor = .secondaryLabel
        codeLabel.lineBreakMode = .byTruncatingTail

        dateLabel.font = .preferredFont(forTextStyle: .caption2)
        dateLabel.textColor = .tertiaryLabel

        statusBadge.font = .systemFont(ofSize: 11, weight: .semibold)
        statusBadge.layer.cornerRadius = 10
        statusBadge.clipsToBounds = true
        statusBadge.insets = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)
        statusBadge.setContentHuggingPriority(.required, for: .horizontal)
        statusBadge.setContentCompressionResistancePriority(
            .required, for: .horizontal)

        let textStack = UIStackView(arrangedSubviews: [
            titleLabel, brandLabel, codeLabel, dateLabel
        ])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .leading

        let hstack = UIStackView(arrangedSubviews: [
            thumbnail, textStack, statusBadge
        ])
        hstack.axis = .horizontal
        hstack.spacing = 12
        hstack.alignment = .center
        hstack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(hstack)

        NSLayoutConstraint.activate([
            hstack.topAnchor.constraint(
                equalTo: contentView.topAnchor, constant: 8),
            hstack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor, constant: 16),
            hstack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor, constant: -16),
            hstack.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor, constant: -8),
        ])
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        imageTask = nil
        thumbnail.image = nil
        thumbnail.contentMode = .scaleAspectFill
    }

    func configure(with entry: ScanEntry) {
        titleLabel.text = entry.productName ?? Strings.Common.unknownProduct

        if let brand = entry.brand, !brand.isEmpty {
            brandLabel.text = brand
            brandLabel.isHidden = false
        } else {
            brandLabel.isHidden = true
        }

        codeLabel.text = entry.code ?? ""

        if let date = entry.scannedAt {
            dateLabel.text = date.formatted(
                date: .abbreviated, time: .shortened)
            dateLabel.isHidden = false
        } else {
            dateLabel.isHidden = true
        }

        let isVerified = entry.isVerified
        statusBadge.text = isVerified ? Strings.Status.genuine : Strings.Status.unverified
        statusBadge.textColor = isVerified ? .systemGreen : .systemRed
        statusBadge.backgroundColor = (isVerified
                                       ? UIColor.systemGreen
                                       : UIColor.systemRed)
            .withAlphaComponent(0.12)

        let fallbackSymbol = isVerified
            ? "checkmark.seal.fill"
            : "xmark.seal.fill"
        let fallbackTint: UIColor = isVerified ? .systemGreen : .systemRed

        if let s = entry.imageURLString, let url = URL(string: s) {
            thumbnail.image = UIImage(systemName: fallbackSymbol)
            thumbnail.tintColor = fallbackTint
            thumbnail.contentMode = .center
            imageTask = URLSession.shared.dataTask(with: url) {
                [weak self] data, _, _ in
                guard let data, let image = UIImage(data: data) else { return }
                DispatchQueue.main.async {
                    self?.thumbnail.image = image
                    self?.thumbnail.contentMode = .scaleAspectFill
                }
            }
            imageTask?.resume()
        } else {
            thumbnail.image = UIImage(systemName: fallbackSymbol)
            thumbnail.tintColor = fallbackTint
            thumbnail.contentMode = .center
        }

        let status = isVerified ? Strings.Status.genuine : Strings.Status.unverified
        let name = entry.productName ?? Strings.Common.unknownProduct
        let date = entry.scannedAt?.formatted(
            date: .abbreviated, time: .shortened) ?? ""
        accessibilityLabel = Strings.History.rowAccessibility(
            status: status, name: name, scannedAt: date)
    }
}

final class ContentPlaceholderView: UIView {

    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        iconView.tintColor = .secondaryLabel
        iconView.preferredSymbolConfiguration =
            UIImage.SymbolConfiguration(pointSize: 56)
        iconView.contentMode = .center
        iconView.isAccessibilityElement = false

        titleLabel.font = .preferredFont(forTextStyle: .title2)
        titleLabel.textAlignment = .center

        messageLabel.font = .preferredFont(forTextStyle: .subheadline)
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [
            iconView, titleLabel, messageLabel
        ])
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    convenience init() { self.init(frame: .zero) }

    func configure(systemImage: String, title: String, message: String) {
        iconView.image = UIImage(systemName: systemImage)
        titleLabel.text = title
        messageLabel.text = message
    }
}
