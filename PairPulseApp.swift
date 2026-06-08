//
//  PairPulseApp.swift
//  PairPulse
//
//  Created by Vigneswaran Madappan chinnasami on 5/25/26.
//
import SwiftUI
import Firebase

@main
struct PairPulseApp: App {

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
