//  Loadable.swift
//  Lumen
//
//  Generic state machine for any async-fetched view: idle / loading / loaded / empty / failed.

import Foundation

enum Loadable<Value> {
    case idle
    case loading
    case loaded(Value)
    case empty
    case failed(Error)

    var value: Value? {
        if case .loaded(let v) = self { return v }
        return nil
    }
    var isLoading: Bool { if case .loading = self { return true }; return false }
    var isEmpty:   Bool { if case .empty   = self { return true }; return false }
    var error: Error? {
        if case .failed(let e) = self { return e }
        return nil
    }
}
