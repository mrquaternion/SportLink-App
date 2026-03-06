//
//  BookingsSegmentedController.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-26.
//

import SwiftUI
import UIKit
import JXSegmentedView

final class BookingsSegmentedViewController: UIViewController {
    private var titles: [String] {
        [
            "hosting".localizedFirstCapitalized,
            "going".localizedFirstCapitalized,
            "bookmarked".localizedFirstCapitalized
        ]
    }
    private let initialIndex: Int
    
    private let segmentedView = JXSegmentedView()
    private let dataSource = JXSegmentedTitleDataSource()
    private var listContainerView: JXSegmentedListContainerView!

    private(set) var selectedIndex: Int
    var onIndexChanged: ((Int) -> Void)?

    init(initialIndex: Int = 0) {
        self.initialIndex = initialIndex
        self.selectedIndex = initialIndex
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        self.initialIndex = 0
        self.selectedIndex = 0
        super.init(coder: coder)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "CustomBackgroundComponent")
        
        setupSegmentedView()
        setupListContainer()
        layout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshTitles()
    }
    
    private func setupSegmentedView() {
        dataSource.titles = titles
        dataSource.isTitleColorGradientEnabled = true
        dataSource.titleNormalColor = .secondaryLabel
        dataSource.titleSelectedColor = .label
        
        let screenWidth = UIScreen.main.bounds.width
        let itemWidth = screenWidth / CGFloat(titles.count)
        dataSource.itemWidth = itemWidth
        dataSource.itemSpacing = 0
        
        dataSource.reloadData(selectedIndex: initialIndex)
        
        segmentedView.dataSource = dataSource
        segmentedView.defaultSelectedIndex = initialIndex
        segmentedView.delegate = self
        
        let indicator = JXSegmentedIndicatorLineView()
        indicator.indicatorWidth = JXSegmentedViewAutomaticDimension
        indicator.indicatorHeight = 3
        indicator.verticalOffset = 0
        segmentedView.indicators = [indicator]
        
        view.addSubview(segmentedView)
    }

    private func refreshTitles() {
        dataSource.titles = titles
        dataSource.reloadData(selectedIndex: selectedIndex)
        segmentedView.reloadData()
    }
    
    private func setupListContainer() {
        listContainerView = JXSegmentedListContainerView(dataSource: self)
        segmentedView.listContainer = listContainerView
        segmentedView.reloadData()
        view.addSubview(listContainerView)
    }
    
    private func layout() {
        segmentedView.translatesAutoresizingMaskIntoConstraints = false
        listContainerView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            segmentedView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            segmentedView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            segmentedView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            segmentedView.heightAnchor.constraint(equalToConstant: 44),
            
            listContainerView.topAnchor.constraint(equalTo: segmentedView.bottomAnchor),
            listContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            listContainerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            listContainerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    func setSelectedIndex(_ index: Int) {
        guard index >= 0 && index < titles.count else { return }
        selectedIndex = index
        segmentedView.defaultSelectedIndex = index
        guard listContainerView != nil else { return }
        segmentedView.selectItemAt(index: index)
        listContainerView.didClickSelectedItem(at: index)
    }
}

extension BookingsSegmentedViewController: JXSegmentedListContainerViewDataSource {
    func numberOfLists(in listContainerView: JXSegmentedListContainerView) -> Int {
        titles.count
    }
    
    func listContainerView(_ listContainerView: JXSegmentedListContainerView, initListAt index: Int) -> JXSegmentedListContainerViewListDelegate {
        let view: AnyView
        switch index {
        case 0: view = AnyView(HostedActivitiesView())
        case 1: view = AnyView(GoingActivitiesView())
        default: view = AnyView(BookmarkedActivitiesView())
        }
        
        return HostingController(rootView: view)
    }
}

extension BookingsSegmentedViewController: JXSegmentedViewDelegate {
    func segmentedView(_ segmentedView: JXSegmentedView,
                       didClickSelectedItemAt index: Int) {
        listContainerView.didClickSelectedItem(at: index)
    }

    func segmentedView(_ segmentedView: JXSegmentedView, didSelectedItemAt index: Int) {
        selectedIndex = index
        onIndexChanged?(index)
    }
}

final class HostingController: UIHostingController<AnyView>, JXSegmentedListContainerViewListDelegate {
    func listView() -> UIView {
        view
    }
}
