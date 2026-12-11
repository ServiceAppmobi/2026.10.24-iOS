//
//  MyServicesViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 tab_my_service.xml Parity)
//

import UIKit

class MyServicesViewController: UIViewController {

    enum TabIndex: Int {
        case pendingServiceRequests
        case acceptedServiceRequests
        case finishedServiceRequests
    }

    var currentViewController: UIViewController?
    var pendingServiceRequestsViewController: PendingServiceRequestsViewController?
    var acceptedServiceRequestsViewController: AcceptedServiceRequestsViewController?
    var finishedServiceRequestsViewController: FinishedServiceRequestsViewController?

    @IBOutlet weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet weak var contentView: UIView!
    @IBOutlet weak var myOrdersSegmentedControl: UISegmentedControl! {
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
        navigationItem.title = ServiceAppI18n.tr("tab_enquiry")

        ServiceTheme.styleAndroidTabControl(myOrdersSegmentedControl)
        if myOrdersSegmentedControl.numberOfSegments >= 3 {
            myOrdersSegmentedControl.setTitle(ServiceAppI18n.tr("enquiry_awaiting"), forSegmentAt: 0)
            myOrdersSegmentedControl.setTitle(ServiceAppI18n.tr("enquiry_pending"), forSegmentAt: 1)
            myOrdersSegmentedControl.setTitle(ServiceAppI18n.tr("enquiry_completed"), forSegmentAt: 2)
        }

        myOrdersSegmentedControl.selectedSegmentIndex = TabIndex.pendingServiceRequests.rawValue
        displayCurrentTab(TabIndex.pendingServiceRequests.rawValue)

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
        case TabIndex.pendingServiceRequests.rawValue:
            if pendingServiceRequestsViewController == nil {
                pendingServiceRequestsViewController = self.storyboard?.instantiateViewController(withIdentifier: "PendingServiceRequestsViewController") as? PendingServiceRequestsViewController
            }
            return pendingServiceRequestsViewController

        case TabIndex.acceptedServiceRequests.rawValue:
            if acceptedServiceRequestsViewController == nil {
                acceptedServiceRequestsViewController = self.storyboard?.instantiateViewController(withIdentifier: "AcceptedServiceRequestsViewController") as? AcceptedServiceRequestsViewController
            }
            return acceptedServiceRequestsViewController

        case TabIndex.finishedServiceRequests.rawValue:
            if finishedServiceRequestsViewController == nil {
                finishedServiceRequestsViewController = self.storyboard?.instantiateViewController(withIdentifier: "FinishedServiceRequestsViewController") as? FinishedServiceRequestsViewController
            }
            return finishedServiceRequestsViewController

        default:
            return nil
        }
    }
}
