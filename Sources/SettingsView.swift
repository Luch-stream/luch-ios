// Minimal settings: which device this is and what it runs. Nothing here changes the protocol.
// The sheet follows the same dark palette as every other screen.
// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    /// A tab of its own (MainView), not a sheet: no Done button.
    var inTab = false
    /// The TVs this phone paired with (the gallery's and the screen broadcast's): Forget TVs. Nil: no such card.
    var tvs: TVs?
    @State private var keepsVideo = BackgroundKeeper.keepsVideo
    @State private var confirmForget = false
    @State private var forgot = false

    var body: some View {
        NavigationStack {
            ZStack {
                LuchStyle.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                    codecCard
                    galleryCard
                    if tvs != nil { pairingsCard }
                    infoCard
                    hintCard
                    Spacer(minLength: 0)
                    if !inTab {
                    HStack {
                        Spacer()
                        PrimaryActionButton(title: tr("settings.done"), systemImage: "checkmark") {
                            dismiss()
                        }
                        Spacer()
                    }
                    }
                    }
                    .padding(20)
                }
            }
            .navigationTitle(tr("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(LuchStyle.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .presentationBackground(LuchStyle.background)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    @State private var video = CodecSettings.video
    @State private var audio = CodecSettings.audio
    @State private var divisor = CodecSettings.streamDivisor

    private var codecCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("settings.codecs"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(LuchStyle.secondaryText)

            Picker(tr("settings.video"), selection: $video) {
                ForEach(VideoPreference.available) { choice in
                    Text(choice.title).tag(choice)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: video) { _, new in CodecSettings.video = new }

            Picker(tr("settings.audio"), selection: $audio) {
                ForEach(AudioPreference.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: audio) { _, new in CodecSettings.audio = new }

            Picker(tr("settings.frame-divider"), selection: $divisor) {
                Text("auto").tag(0)
                Text("1").tag(1)
                Text("1/2").tag(2)
                Text("1/4").tag(4)
            }
            .pickerStyle(.segmented)
            .onChange(of: divisor) { _, new in
                CodecSettings.streamDivisor = new
                tvs?.refreshBroadcastTarget()
            }

            Text(tr("settings.codec-auto-hint"))
                .font(.caption)
                .foregroundStyle(LuchStyle.secondaryText)
            Text(tr("settings.frame-divider-hint"))
                .font(.caption)
                .foregroundStyle(LuchStyle.secondaryText)
        }
        .padding(16)
        .glassSurface(cornerRadius: 20)
    }

    private var galleryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(tr("settings.background-video"), isOn: $keepsVideo)
                .onChange(of: keepsVideo) { _, new in BackgroundKeeper.keepsVideo = new }
                .font(.subheadline)
            Text(tr("settings.background-video-hint"))
                .font(.caption)
                .foregroundStyle(LuchStyle.secondaryText)
        }
        .padding(16)
        .glassSurface(cornerRadius: 20)
    }

    /// A TV whose Luch was reinstalled or reset shows another key, and the phone refuses it until it forgets the
    /// old one; the broadcast extension keeps pins of its own, and hears this over its line at its next start.
    private var pairingsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(role: .destructive) {
                confirmForget = true
            } label: {
                Label(tr("settings.forget-tvs"), systemImage: "lock.open")
            }
            .font(.subheadline)
            .confirmationDialog(tr("settings.forget-tvs-ask"),
                                isPresented: $confirmForget,
                                titleVisibility: .visible) {
                Button(tr("settings.forget"), role: .destructive) {
                    tvs?.forgetPairings()
                    forgot = true
                }
            }
            Text(forgot
                ? tr("settings.forgotten")
                : tr("settings.forget-tvs-hint"))
                .font(.caption)
                .foregroundStyle(LuchStyle.secondaryText)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: 20)
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            row(tr("settings.device"), value: UIDevice.current.name)
            Rectangle()
                .fill(LuchStyle.separator)
                .frame(height: 0.5)
            row(tr("settings.version"), value: version)
        }
        .padding(.horizontal, 16)
        .glassSurface(cornerRadius: 20)
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tr("settings.how-to-start"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(LuchStyle.secondaryText)
            Text(tr("settings.how-to-start-hint"))
            .font(.footnote)
            .foregroundStyle(LuchStyle.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(cornerRadius: 20)
    }

    private func row(_ title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(LuchStyle.primaryText)
            Spacer(minLength: 8)
            Text(value)
                .foregroundStyle(LuchStyle.secondaryText)
                .lineLimit(1)
                .truncationMode(.middle)
                .minimumScaleFactor(0.8)
        }
        .font(.subheadline)
        .padding(.vertical, 14)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "0.1"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }
}
