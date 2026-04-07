//
//  CustomControls.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-29.
//

import SwiftUI

struct CarouselView<Content: View>: View {
    let pageCount: Int
    @Binding var currentIndex: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                content()
                    .frame(width: geometry.size.width)
            }
            .frame(width: geometry.size.width, alignment: .leading)
            .offset(x: -CGFloat(currentIndex) * geometry.size.width)
            .animation(.spring(duration: 0.7), value: currentIndex)
        }
    }
}

struct GestureButtonScrollView<Label: View>: View {
    private let tempsAppuiLong: TimeInterval
    private let actionAppui: () -> Void
    private let actionAppuiLong: () -> Void
    private let actionFin: () -> Void
    private let releaseAction: () -> Void
    private let label: () -> Label

    @State private var isTrackingPress = false
    @State private var didCancelTap = false
    @State private var didTriggerLongPress = false
    @State private var labelSize: CGSize = .zero
    @State private var longPressWorkItem: DispatchWorkItem?
    
    init(
        actionAppui: @escaping () -> Void = {},
        tempsAppuiLong: TimeInterval = 1,
        actionAppuiLong: @escaping () -> Void = {},
        actionFin: @escaping () -> Void = {},
        actionRelachement: @escaping () -> Void = {},
        etiquette: @escaping () -> Label
    ) {
        self.tempsAppuiLong = tempsAppuiLong
        self.actionAppui = actionAppui
        self.actionAppuiLong = actionAppuiLong
        self.actionFin = actionFin
        self.releaseAction = actionRelachement
        self.label = etiquette
    }
    
    var body: some View {
        label()
            .contentShape(Rectangle())
            .background(
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { labelSize = proxy.size }
                        .onChange(of: proxy.size) { _, newValue in
                            labelSize = newValue
                        }
                }
            )
            .simultaneousGesture(pressGesture)
    }

    private var pressGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if !isTrackingPress {
                    isTrackingPress = true
                    didCancelTap = false
                    didTriggerLongPress = false
                    actionAppui()
                    scheduleLongPressIfNeeded()
                }

                guard !didCancelTap else { return }

                if exceedsTapMovementThreshold(value.translation) {
                    cancelActivePress()
                }
            }
            .onEnded { value in
                let shouldTriggerRelease = isTrackingPress &&
                    !didCancelTap &&
                    isLocationInsideLabel(value.location)

                finishActivePress()

                if shouldTriggerRelease {
                    releaseAction()
                }
            }
    }

    private func scheduleLongPressIfNeeded() {
        guard tempsAppuiLong >= 0 else { return }

        longPressWorkItem?.cancel()

        let workItem = DispatchWorkItem {
            guard isTrackingPress, !didCancelTap, !didTriggerLongPress else { return }
            didTriggerLongPress = true
            actionAppuiLong()
        }

        longPressWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + tempsAppuiLong, execute: workItem)
    }

    private func cancelActivePress() {
        guard isTrackingPress else { return }

        didCancelTap = true
        finishActivePress()
    }

    private func finishActivePress() {
        longPressWorkItem?.cancel()
        longPressWorkItem = nil

        guard isTrackingPress else { return }

        isTrackingPress = false
        actionFin()
    }

    private func exceedsTapMovementThreshold(_ translation: CGSize) -> Bool {
        abs(translation.width) > 12 || abs(translation.height) > 12
    }

    private func isLocationInsideLabel(_ location: CGPoint) -> Bool {
        CGRect(origin: .zero, size: labelSize).contains(location)
    }
}
