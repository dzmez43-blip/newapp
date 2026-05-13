//  DebouncedText.swift
//  Lumen
//
//  300ms debouncer for search inputs. Use as @StateObject in a view, bind
//  the TextField to `text`, observe `debounced`.

import Foundation
import Combine

@MainActor
final class DebouncedText: ObservableObject {
    @Published var text: String = ""
    @Published private(set) var debounced: String = ""

    private var bag = Set<AnyCancellable>()

    init(initial: String = "", delay: TimeInterval = 0.300) {
        self.text = initial
        self.debounced = initial
        $text
            .removeDuplicates()
            .debounce(for: .seconds(delay), scheduler: DispatchQueue.main)
            .sink { [weak self] value in
                self?.debounced = value
            }
            .store(in: &bag)
    }
}
