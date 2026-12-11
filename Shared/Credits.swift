import Foundation

/// Open-source projects the Retro & Classic themes are built on (shown in Settings → Credits).
enum Credits {
    struct Item: Identifiable { let name: String; let url: String; let copyright: String; let usedFor: String; var id: String { name } }

    static let items: [Item] = [
        Item(name: "98.css", url: "https://github.com/jdan/98.css", copyright: "Copyright 2020 Jordan Scales", usedFor: "95 theme: window bevels, title bar and the pixel-art minimize / maximize / close glyphs."),
        Item(name: "XP.css", url: "https://github.com/botoxparty/XP.css", copyright: "Copyright 2020 Adam Hammad, Jordan Scales", usedFor: "XP theme: Luna title-bar gradient, window border colors and the pixel-art caption buttons."),
        Item(name: "7.css", url: "https://github.com/khang-nd/7.css", copyright: "Copyright (c) 2021 Khang Nguyen Duy", usedFor: "7 theme: glass window frame, caption button gradients and title styling."),
        Item(name: "makeaero", url: "https://github.com/Visnalize/makeaero", copyright: "Copyright (c) 2025 Visnalize", usedFor: "Frutiger Aero themes: glass window recipe (sheen, shine, edge highlights) and the wallpapers, rendered with its wallpaper generator."),
    ]

    static let mitText = "Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."
}
