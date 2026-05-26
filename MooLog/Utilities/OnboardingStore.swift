//
//  OnboardingStore.swift
//  MooLog
//

import Foundation

enum OnboardingStore {
    private static let completedKey = "onboarding.completed"

    static var shouldShow: Bool {
        !UserDefaults.standard.bool(forKey: completedKey)
    }

    static func markCompleted() {
        UserDefaults.standard.set(true, forKey: completedKey)
    }

    static func requestShow() {
        NotificationCenter.default.post(name: .onboardingRequestShow, object: nil)
    }
}

extension Notification.Name {
    static let onboardingRequestShow = Notification.Name("onboardingRequestShow")
}
