import SwiftUI

struct ContentView: View {

    @StateObject private var libraryVM = LibraryViewModel()
    @StateObject private var timelineVM = TimelineViewModel()
    @StateObject private var previewVM = PreviewViewModel()
    @StateObject private var exportVM = ExportViewModel()

    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            LibraryView(viewModel: libraryVM, timelineVM: timelineVM)
                .tabItem {
                    Label("Library", systemImage: "film.stack")
                }
                .tag(0)

            TimelineView(viewModel: timelineVM, libraryVM: libraryVM)
                .tabItem {
                    Label("Timeline", systemImage: "timeline.selection")
                }
                .tag(1)

            PreviewView(viewModel: previewVM, timelineVM: timelineVM)
                .tabItem {
                    Label("Preview", systemImage: "play.rectangle.fill")
                }
                .tag(2)

            ExportView(viewModel: exportVM, timelineVM: timelineVM)
                .tabItem {
                    Label("Export", systemImage: "square.and.arrow.up.fill")
                }
                .tag(3)
        }
        .accentColor(.orange)
        .preferredColorScheme(.dark)
        .onChange(of: selectedTab) { tab in
            if tab == 2 && !timelineVM.timelineClips.isEmpty {
                previewVM.buildPreview(clips: timelineVM.timelineClips, transitions: timelineVM.transitions)
            }
        }
    }
}
