// HomeStore.swift
// The app reads homes from the static `HomeSamples` array, not from JSON.

import Foundation

enum HomeStore {
    static var all: [Home] { HomeSamples }
}
