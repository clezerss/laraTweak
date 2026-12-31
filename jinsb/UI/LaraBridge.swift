import UIKit
import SwiftUI

@objc(LaraBridge)
public final class LaraBridge: NSObject {
    @objc public static func makeRootViewController() -> UIViewController {
        let root = LaraRootView()
        let host = UIHostingController(rootView: root)
        host.view.backgroundColor = UIColor.black
        return host
    }
}
