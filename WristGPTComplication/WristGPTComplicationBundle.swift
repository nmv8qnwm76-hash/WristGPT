//
//  WristGPTComplicationBundle.swift
//  WristGPTComplication
//
//  Created by Matthew Russell on 7/20/26.
//

import WidgetKit
import SwiftUI

@main
struct WristGPTComplicationBundle: WidgetBundle {
    var body: some Widget {
        WristGPTComplication()
        WristGPTComplicationControl()
    }
}
