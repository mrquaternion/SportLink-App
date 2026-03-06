//
//  BadgeMarkerAnnotationView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-14.
//

import MapKit


class BadgeMarkerAnnotationView: MKMarkerAnnotationView {
    private let badgeView = UIView()
    private let badgeLabel = UILabel()
    
    override var annotation: MKAnnotation? {
        didSet { configure() }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
        if selected { badgeView.isHidden = true }
    }
    
    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        
        setupBadge()
        configure()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupBadge()
    }
    
    private func configure() {
        switch annotation {
        case let infraAn as InfrastructureAnnotation:
            markerTintColor = UIColor(named: "DefaultColourPrimary")
            glyphImage = imageForSports(infraAn.sports)
            clusteringIdentifier = nil
            canShowCallout = false
            
            let eventsCount = infraAn.infrastructure.eventsCount
            if eventsCount > 0 {
                setBadge("\(eventsCount)")
            } else {
                setBadge(nil)
            }
            
        case let parkAn as ParkAnnotation:
            glyphImage = UIImage(systemName: "tree.fill")
            markerTintColor = UIColor(red: 123/255.0, green: 171/255.0, blue: 104/255.0, alpha: 1.0)
            clusteringIdentifier = "cluster"
            displayPriority = .defaultHigh
            canShowCallout = false
            
            let totalEventsCount = parkAn.park.totalEventsCount
            if totalEventsCount > 0 {
                setBadge("\(totalEventsCount)")
            } else {
                setBadge(nil)
            }
            
            
        case let cluster as MKClusterAnnotation:
            markerTintColor = .gray
            glyphText = "\(cluster.memberAnnotations.count)"
            glyphImage = nil
            clusteringIdentifier = nil
            canShowCallout = false
            setBadge(nil)
            
        default:
            markerTintColor = .gray
            glyphImage = nil
            glyphText = nil
            setBadge(nil)
        }
    }
    
    private func setupBadge() {
        badgeView.backgroundColor = UIColor(red: 100/255, green: 100/255, blue: 100/255, alpha: 1.0)
        badgeView.layer.cornerRadius = 8
        badgeView.clipsToBounds = true
        badgeView.translatesAutoresizingMaskIntoConstraints = false
        
        badgeLabel.font = .boldSystemFont(ofSize: 10)
        badgeLabel.textColor = .white
        badgeLabel.textAlignment = .center
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        
        badgeView.addSubview(badgeLabel)
        addSubview(badgeView)
        
        NSLayoutConstraint.activate([
            badgeLabel.topAnchor.constraint(equalTo: badgeView.topAnchor, constant: 3),
            badgeLabel.bottomAnchor.constraint(equalTo: badgeView.bottomAnchor, constant: -3),
            badgeLabel.leadingAnchor.constraint(equalTo: badgeView.leadingAnchor, constant: 8),
            badgeLabel.trailingAnchor.constraint(equalTo: badgeView.trailingAnchor, constant: -8),
            
            badgeView.bottomAnchor.constraint(equalTo: topAnchor, constant: 16),
            badgeView.leadingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            badgeView.heightAnchor.constraint(equalToConstant: 16),
        ])
    }
    
    func setBadge(_ text: String?) {
        badgeLabel.text = text
        badgeView.isHidden = text == nil
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        bringSubviewToFront(badgeView)
    }
}
