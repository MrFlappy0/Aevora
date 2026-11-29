//
//  AevoraWidgetsBundle.swift
//  AevoraWidgets
//
//  Created by Théo Noël on 28/11/2026.
//

import WidgetKit
import SwiftUI

@main
struct AevoraWidgetsBundle: WidgetBundle {
    var body: some Widget {
        AevoraWidgets()
        #if os(iOS)
        AevoraLiveActivity()
        AevoraFocusControl()
        #endif
    }
}
