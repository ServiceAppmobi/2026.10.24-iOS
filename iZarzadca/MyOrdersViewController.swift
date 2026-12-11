//
//  MyOrdersViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 tab_my_order.xml Parity)
//

import UIKit

class MyOrdersViewController: UIViewController {

    enum TabIndex: Int {
        case acceptedOrders
        case pendingOrders
        case finishedOrders
    }

    var currentViewController: UIViewController?
    var acceptedOrdersViewController: AcceptedOrdersViewController?
    var pendingOrdersViewController: PendingOrdersViewController?
    var finishedOrdersViewController: FinishedOrdersViewController?

    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var myOrdersSegmentedControl: UISegmentedControl! {
        didSet {
            ServiceTheme.styleAndroidTabControl(myOrdersSegmentedControl)
        }
    }

    @IBAction func switchOrders(_ sender: UISegmentedControl) {
        if let current = self.currentViewController {
            current.willMove(toParent: nil)
            current.view.removeFromSuperview()
            current.removeFromParent()
        }
        displayCurrentTab(sender.selectedSegmentIndex)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        contentView.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.title = ServiceAppI18n.tr("tab_my_orders")
        ServiceTheme.styleAndroidTabControl(myOrdersSegmentedControl)

        myOrdersSegmentedControl.selectedSegmentIndex = TabIndex.acceptedOrders.rawValue
        displayCurrentTab(TabIndex.acceptedOrders.rawValue)

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        currentViewController?.view.frame = contentView.bounds
    }

    func displayCurrentTab(_ tabIndex: Int) {
        guard let vc = viewControllerForSelectedSegmentIndex(tabIndex) else { return }
        self.addChild(vc)
        vc.view.frame = self.contentView.bounds
        vc.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.contentView.addSubview(vc.view)
        vc.didMove(toParent: self)
        self.currentViewController = vc
    }

    func viewControllerForSelectedSegmentIndex(_ index: Int) -> UIViewController? {
        switch index {
        case TabIndex.acceptedOrders.rawValue:
            if acceptedOrdersViewController == nil {
                acceptedOrdersViewController = self.storyboard?.instantiateViewController(withIdentifier: "AcceptedOrdersViewController") as? AcceptedOrdersViewController
            }
            return acceptedOrdersViewController

        case TabIndex.pendingOrders.rawValue:
            if pendingOrdersViewController == nil {
                pendingOrdersViewController = self.storyboard?.instantiateViewController(withIdentifier: "PendingOrdersViewController") as? PendingOrdersViewController
            }
            return pendingOrdersViewController

        case TabIndex.finishedOrders.rawValue:
            if finishedOrdersViewController == nil {
                finishedOrdersViewController = self.storyboard?.instantiateViewController(withIdentifier: "FinishedOrdersViewController") as? FinishedOrdersViewController
            }
            return finishedOrdersViewController

        default:
            return nil
        }
    }
}
