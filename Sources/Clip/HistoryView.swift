// What the history window shows: the list on the left, the selected entry large on the right.
// No SwiftUI macros (@State, #Preview): the Command Line Tools don't have them.

import ClipCore
import Observation
import SwiftUI

@MainActor
@Observable
final class HistoryModel {
    var picker = Picker()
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
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    tab("History", .history)
                    tab("Favorites", .favorites)
                    tab("Prompts", .prompts)
                    Spacer()
                    Text("←  →").font(.system(size: 12)).foregroundStyle(.secondary).padding(.trailing, 8)
                }
                .padding([.horizontal, .top], 8)
                list
            }
            .frame(width: 340)
            Divider()
            preview.frame(width: 440)
        }
        .frame(height: 470)
        .background(Color(nsColor: .windowBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.15)))
    }

    private func tab(_ title: String, _ list: ClipCore.Picker.List) -> some View {
        let isShown = model.picker.list == list
        return Text(title)
            .font(.system(size: 12, weight: isShown ? .semibold : .regular))
            .foregroundStyle(isShown ? .primary : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(isShown ? Color.primary.opacity(0.1) : .clear, in: Capsule())
            .contentShape(Capsule())
            .onTapGesture { model.picker.show(list) }
    }

    private var list: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(Array(model.picker.rows.enumerated()), id: \.element.id) { index, entry in
                        Row(
                            entry: entry, thumbnail: model.thumbnails[entry.id],
                            isSelected: index == model.picker.selected, star: star(for: entry),
                            mark: model.picker.number(of: entry)
                        )
                        .onTapGesture { model.picker.select(index) }
                    }
                }
                .padding(8)
            }
            .onChange(of: model.picker.selected) { showCurrent(scroll) }
            .onAppear { showCurrent(scroll) }
        }
        // Each list starts with its own scroll position.
        .id(model.picker.list)
    }

    private func showCurrent(_ scroll: ScrollViewProxy) {
        if let current = model.picker.current { scroll.scrollTo(current.id) }
    }

    private func star(for entry: Entry) -> String? {
        guard model.picker.list != .prompts else { return nil }
        if model.picker.favorites.contains(entry) { return "star.fill" }
        return model.picker.list == .favorites ? "star" : nil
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
                Text(emptyMessage)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Divider()
            VStack(alignment: .leading, spacing: 4) {
                Text(releaseMessage)
                Text(keys).foregroundStyle(.secondary)
            }
        }
        .font(.system(size: 12))
        .padding(16)
    }

    private var releaseMessage: String {
        let count = model.picker.result.count
        if count == 0 { return model.picker.current == nil ? "Nothing to paste" : "A prompt takes only text" }
        return model.picker.markedRows.isEmpty ? "Release to paste" : "Release to paste \(count) marked"
    }

    private var emptyMessage: String {
        switch model.picker.list {
        case .history: "Nothing copied yet"
        case .favorites: "No favorites yet\nGo back with ←, then press \(Config.favoriteKey.name) on a row"
        case .prompts: "No prompts yet\nPress \(Config.editorKey.name) to write one"
        }
    }

    private var keys: String {
        let current = model.picker.current
        let isFavorite = current.map(model.picker.favorites.contains) ?? false
        let isMarked = current.flatMap(model.picker.number) != nil
        let star = "\(Config.favoriteKey.name) \(isFavorite ? "unstar" : "star")"
        let mark = "\(Config.markKey.name) \(isMarked ? "unmark" : "mark")"
        let own: [String] =
            switch model.picker.list {
            case .history: [mark, star]
            case .favorites: [star, "\(Config.topKey.name) move to top"]
            case .prompts: []
            }
        let editor = model.picker.opensEditor ? ["\(Config.editorKey.name) editor"] : []
        return (["V or ↓ next", "↑ previous"] + own + editor + ["C cancel"]).joined(separator: ",  ")
    }
}

private struct Row: View {
    let entry: Entry
    let thumbnail: CGImage?
    let isSelected: Bool
    /// The symbol name, or nil for no star.
    let star: String?
    let mark: Int?

    var body: some View {
        HStack(spacing: 10) {
            switch entry.content {
            case .text(let text):
                Text(entry.title ?? firstLine(of: text) ?? "(only spaces)").lineLimit(1)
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
            if let star {
                Image(systemName: star)
                    .font(.system(size: 12))
                    .foregroundStyle(isSelected ? .white : .orange)
            }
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
        if let date {
            let isToday = Calendar.current.isDateInToday(date)
            parts.append(
                isToday
                    ? date.formatted(date: .omitted, time: .shortened)
                    : date.formatted(date: .abbreviated, time: .omitted))
        }
        if let app { parts.append(app) }
        return parts.joined(separator: ", ")
    }
}
