// What the history window shows: the list on the left, the selected entry large on the right.
// No SwiftUI macros (@State, #Preview): the Command Line Tools don't have them.

import ClipCore
import Observation
import SwiftUI

@MainActor
@Observable
final class HistoryModel {
    var picker = Picker(entries: [])
    var thumbnails: [Entry.ID: CGImage] = [:]
}

struct HistoryView: View {
    let model: HistoryModel

    static func host(_ model: HistoryModel) -> NSView {
        let view = NSHostingView(rootView: HistoryView(model: model))
        view.frame.size = view.fittingSize
        return view
    }

    var body: some View {
        HStack(spacing: 0) {
            list.frame(width: 340)
            Divider()
            preview.frame(width: 440)
        }
        .frame(height: 470)
        .background(Color(nsColor: .windowBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.15)))
    }

    private var list: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(Array(model.picker.entries.enumerated()), id: \.element.id) { index, entry in
                        Row(
                            number: index < 9 ? index + 1 : nil, entry: entry,
                            thumbnail: model.thumbnails[entry.id],
                            isSelected: index == model.picker.selected,
                            mark: model.picker.number(of: entry)
                        )
                        .onTapGesture { model.picker.select(index) }
                    }
                }
                .padding(8)
            }
            .onChange(of: model.picker.selected) {
                if let current = model.picker.current { scroll.scrollTo(current.id) }
            }
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let entry = model.picker.current {
                Group {
                    switch entry.content {
                    case .text(let text):
                        Text(text.prefix(4000))
                            .font(.system(size: 13, design: .monospaced))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    case .image(let png, _, _):
                        if let image = NSImage(data: png) {
                            Image(nsImage: image)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .outlined(radius: 6)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
                .clipped()
                Text(entry.caption).foregroundStyle(.secondary)
            } else {
                Text("Nothing copied yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Divider()
            Text(hint).foregroundStyle(.secondary)
        }
        .font(.system(size: 12))
        .padding(16)
    }

    private var hint: String {
        let count = model.picker.result.count
        let paste = count > 1 ? "Release to paste \(count)" : "Release to paste"
        return "\(paste).  V next,  → mark,  ← unmark,  C cancel"
    }
}

private struct Row: View {
    let number: Int?
    let entry: Entry
    let thumbnail: CGImage?
    let isSelected: Bool
    let mark: Int?

    var body: some View {
        HStack(spacing: 10) {
            Text(number.map(String.init) ?? "")
                .foregroundStyle(isSelected ? .white : .secondary)
                .frame(width: 14)
            switch entry.content {
            case .text(let text):
                Text(firstLine(of: text)).lineLimit(1)
            case .image:
                thumbnailView
                VStack(alignment: .leading, spacing: 2) {
                    Text("Image")
                    Text(entry.caption)
                        .font(.system(size: 11))
                        .foregroundStyle(isSelected ? .white : .secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if let mark {
                Text(String(mark))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 22, height: 22)
                    .background(.yellow, in: Circle())
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(isSelected ? .white : .primary)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: entry.isImage ? 58 : 32)
        .background(isSelected ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
    }

    private var thumbnailView: some View {
        Group {
            if let thumbnail {
                Image(decorative: thumbnail, scale: 2).resizable().aspectRatio(contentMode: .fit)
                    .outlined(radius: 4)
            } else {
                Color.gray.opacity(0.3)
            }
        }
        .frame(width: 76, height: 48)
    }

    private func firstLine(of text: String) -> String {
        let start = text.prefix(1000).split(whereSeparator: \.isNewline)
            .first { !$0.allSatisfy(\.isWhitespace) }
        return start.map { $0.trimmingCharacters(in: .whitespaces) } ?? "(only spaces)"
    }
}

extension View {
    /// Keeps a white screenshot visible on a white window.
    fileprivate func outlined(radius: CGFloat) -> some View {
        clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(.gray.opacity(0.35)))
    }
}

extension Entry {
    fileprivate var caption: String {
        var parts: [String] = []
        if case .image(_, let width, let height) = content { parts.append("\(width) × \(height)") }
        parts.append(date.formatted(date: .omitted, time: .shortened))
        if let app { parts.append(app) }
        return parts.joined(separator: ", ")
    }
}
