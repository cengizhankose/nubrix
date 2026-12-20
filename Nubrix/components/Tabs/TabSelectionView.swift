//
//  TabSelectionView.swift
//  Nubrix
//
//  Created by Hugo Persson on 2024-08-25.
//

import Defaults
import SwiftUI

struct TabSelectionView: View {
    @ObservedObject var coordinator = NubrixCoordinator.shared
    @ObservedObject var inbox = NubrixInbox.shared
    @ObservedObject var dockBadges = DockBadgeStore.shared
    @ObservedObject var layout = NotchTabLayout.shared
    @Environment(\.nubrixPalette) private var palette
    @Namespace var animation
    /// Tab paddings from roomiest to tightest. The header gives the tab bar half of the width left
    /// beside the camera cutout, so the bar uses the roomiest padding that still fits there.
    private static let paddings: [CGFloat] = [8, 6, 4, 2]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Self.paddings, id: \.self) { padding in
                tabBar(padding: padding)
            }
        }
    }

    private func tabBar(padding: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(layout.visibleTabs) { tab in
                    TabButton(label: tab.label, icon: tab.icon, selected: coordinator.currentView == tab.view, badge: inbox.severity(for: tab.view)?.tint ?? (tab.view == .notifications && dockBadges.total > 0 ? InboxSeverity.notice.tint : nil), horizontalPadding: padding) {
                        withAnimation(.smooth) {
                            coordinator.currentView = tab.view
                        }
                    }
                    .frame(height: 26)
                    .foregroundStyle(tab.view == coordinator.currentView ? palette.icon : palette.secondary)
                    .background {
                        if tab.view == coordinator.currentView {
                            Capsule()
                                .fill(coordinator.currentView == tab.view ? palette.surfaceStrong : Color.clear)
                                .matchedGeometryEffect(id: "capsule", in: animation)
                        } else {
                            Capsule()
                                .fill(coordinator.currentView == tab.view ? palette.surfaceStrong : Color.clear)
                                .matchedGeometryEffect(id: "capsule", in: animation)
                                .hidden()
                        }
                    }
            }
        }
        .clipShape(Capsule())
    }
}

#Preview {
    NubrixHeader().environmentObject(NubrixViewModel())
}
