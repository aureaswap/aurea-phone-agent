// AUREA Dive share extension (build 68): Safari share ->
// save the page URL / selected text into the app group ->
// AUREA Dive turns it into a draft question on next open.
// Nothing is sent anywhere from here; the user reviews
// and sends the question in the app. Preparing: the real
// share-sheet flow still needs on-device verification.
import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private var sharedURL: String?
    private var sharedText: String?
    private let label = UILabel()
    private let saveButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        label.numberOfLines = 0
        label.textAlignment = .center
        label.text = "AUREA Diveでこのページについて聞く"
        label.translatesAutoresizingMaskIntoConstraints = false
        saveButton.setTitle("保存してAUREA Diveで聞く",
                            for: .normal)
        saveButton.titleLabel?.font =
            .preferredFont(forTextStyle: .headline)
        saveButton.isEnabled = false
        saveButton.addTarget(
            self, action: #selector(saveAndClose),
            for: .touchUpInside)
        saveButton.translatesAutoresizingMaskIntoConstraints =
            false
        let cancelButton = UIButton(type: .system)
        cancelButton.setTitle("やめる", for: .normal)
        cancelButton.addTarget(
            self, action: #selector(cancel),
            for: .touchUpInside)
        cancelButton.translatesAutoresizingMaskIntoConstraints =
            false
        view.addSubview(label)
        view.addSubview(saveButton)
        view.addSubview(cancelButton)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(
                equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(
                equalTo: view.centerYAnchor, constant: -70),
            label.leadingAnchor.constraint(
                equalTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(
                equalTo: view.trailingAnchor, constant: -24),
            saveButton.centerXAnchor.constraint(
                equalTo: view.centerXAnchor),
            saveButton.topAnchor.constraint(
                equalTo: label.bottomAnchor, constant: 24),
            saveButton.heightAnchor.constraint(
                greaterThanOrEqualToConstant: 44),
            cancelButton.centerXAnchor.constraint(
                equalTo: view.centerXAnchor),
            cancelButton.topAnchor.constraint(
                equalTo: saveButton.bottomAnchor, constant: 8),
            cancelButton.heightAnchor.constraint(
                greaterThanOrEqualToConstant: 44),
        ])
        loadSharedItems()
    }

    private func loadSharedItems() {
        let items = extensionContext?.inputItems
            as? [NSExtensionItem] ?? []
        let providers = items.flatMap {
            $0.attachments ?? []
        }
        let group = DispatchGroup()
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(
                UTType.url.identifier) {
                group.enter()
                provider.loadItem(
                    forTypeIdentifier: UTType.url.identifier,
                    options: nil) { [weak self] item, _ in
                    if let url = item as? URL {
                        self?.sharedURL = url.absoluteString
                    } else if let text = item as? String {
                        self?.sharedURL = text
                    }
                    group.leave()
                }
            } else if provider
                .hasItemConformingToTypeIdentifier(
                    UTType.plainText.identifier) {
                group.enter()
                provider.loadItem(
                    forTypeIdentifier:
                        UTType.plainText.identifier,
                    options: nil) { [weak self] item, _ in
                    if let text = item as? String {
                        self?.sharedText = text
                    }
                    group.leave()
                }
            }
        }
        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            let host = self.sharedURL.flatMap {
                URL(string: $0)?.host
            }
            if let host, !host.isEmpty {
                self.label.text =
                    "\(host) についてAUREA Diveで聞く"
            }
            self.saveButton.isEnabled =
                self.sharedURL != nil
                || self.sharedText != nil
        }
    }

    @objc private func saveAndClose() {
        var dict: [String: String] = [:]
        if let sharedURL { dict["url"] = sharedURL }
        if let sharedText {
            dict["text"] = String(sharedText.prefix(300))
        }
        if !dict.isEmpty,
           let data = try? JSONSerialization.data(
               withJSONObject: dict),
           let raw = String(data: data, encoding: .utf8) {
            UserDefaults(
                suiteName: "group.gg.neighbor.advpilot")?
                .set(raw, forKey: "aurea.sharedInbox")
        }
        extensionContext?.completeRequest(
            returningItems: nil, completionHandler: nil)
    }

    @objc private func cancel() {
        extensionContext?.cancelRequest(
            withError: NSError(
                domain: "AureaShare", code: 1))
    }
}
