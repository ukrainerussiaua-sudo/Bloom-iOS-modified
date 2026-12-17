//
//  ChatThreadList.swift
//  Bloom
//

import SwiftUI
import UIKit

/// One thread in the feed's own UIKit list, so the replies look exactly like the chat.
struct ChatThreadList: UIViewControllerRepresentable {
    let items: [MessageItem]
    let accent: AppAccent
    let seenID: Int
    let topInset: CGFloat
    let composerHeight: CGFloat
    let keyboard: KeyboardTracker
    /// Window frames of the same bubbles in the feed, so the thread's copies fly out of them.
    let sources: [Int: CGRect]
    /// Reply to a bubble without leaving the thread; the shared composer stays open.
    let onReply: (MessageItem) -> Void
    let onClose: () -> Void

    @Environment(ChatContextMenuModel.self) private var contextMenu
    @Environment(ChatThreadModel.self) private var thread
    @Environment(Router.self) private var router

    func makeCoordinator() -> Coordinator {
        Coordinator(onClose: onClose)
    }

    func makeUIViewController(context: Context) -> ChatMessageCollectionController {
        let controller = ChatMessageCollectionController()
        controller.glassIncoming = true
        thread.controller = controller
        controller.hidesReplyChrome = true
        controller.animatesEntrance = true
        controller.keyboard = keyboard
        controller.contextMenu = contextMenu
        controller.transferSources = sources
        controller.onReply = { item in
            onReply(item)
            keyboard.focusComposer()
        }
        controller.onForward = { [weak router] item in
            forward(item, router: router)
        }
        context.coordinator.collectionView = controller.collectionView
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.close))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        controller.collectionView.addGestureRecognizer(tap)
        return controller
    }

    func updateUIViewController(_ controller: ChatMessageCollectionController, context: Context) {
        context.coordinator.onClose = onClose
        controller.contextMenu = contextMenu
        controller.transferSources = sources
        controller.onReply = { item in
            onReply(item)
            keyboard.focusComposer()
        }
        controller.onForward = { [weak router] item in
            forward(item, router: router)
        }
        controller.update(ChatFeedUpdate(
            rows: MessageGrouping.rows(from: items),
            appearing: [],
            seenID: seenID,
            hasMore: false,
            isLoadingOlder: false,
            lifted: contextMenu.liftedRenderID,
            accent: accent,
            topInset: topInset,
            composerHeight: composerHeight
        ))
    }

    private func forward(_ item: MessageItem, router: Router?) {
        keyboard.resetContextMenuLock()
        keyboard.dismiss()
        router?.presentModal(.forward(messageID: item.id))
    }

    /// A tap on the empty space between bubbles closes the thread; taps on bubbles do not.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onClose: () -> Void
        weak var collectionView: UICollectionView?

        init(onClose: @escaping () -> Void) {
            self.onClose = onClose
        }

        @objc func close() {
            onClose()
        }

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            touch.view === collectionView
        }
    }
}
