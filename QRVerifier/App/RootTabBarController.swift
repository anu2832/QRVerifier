import UIKit

final class RootTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        let scanner = UINavigationController(
            rootViewController: ScannerViewController())
        scanner.tabBarItem = UITabBarItem(
            title: Strings.Tabs.scan,
            image: UIImage(systemName: "qrcode.viewfinder"),
            selectedImage: nil
        )

        let history = UINavigationController(
            rootViewController: HistoryViewController())
        history.navigationBar.prefersLargeTitles = true
        history.tabBarItem = UITabBarItem(
            title: Strings.Tabs.history,
            image: UIImage(systemName: "clock.arrow.circlepath"),
            selectedImage: nil
        )

        viewControllers = [scanner, history]
    }
}
