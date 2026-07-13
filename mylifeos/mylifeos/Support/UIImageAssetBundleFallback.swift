import Foundation
import ObjectiveC.runtime
import UIKit

enum UIImageAssetBundleFallback {
    static func installIfNeeded() {
        _ = swizzleOnce
    }

    private static let swizzleOnce: Void = {
        guard
            let original = class_getClassMethod(UIImage.self, #selector(UIImage.init(named:))),
            let swizzled = class_getClassMethod(UIImage.self, #selector(UIImage.ml_imageNamed(_:)))
        else { return }
        method_exchangeImplementations(original, swizzled)
    }()
}

extension UIImage {
    @objc fileprivate class func ml_imageNamed(_ name: String) -> UIImage? {
        // After swizzling, this calls the original UIImage(named:)
        if let image = ml_imageNamed(name) {
            return image
        }

        // Fallback: search other loaded bundles/frameworks for asset catalogs.
        let bundles = Bundle.allBundles + Bundle.allFrameworks
        for bundle in bundles where bundle != .main {
            if let image = UIImage(named: name, in: bundle, compatibleWith: nil) {
                return image
            }
        }
        return nil
    }
}
