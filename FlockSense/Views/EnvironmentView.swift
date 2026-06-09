//
//  EnvironmentView.swift
//  FlockSense
//
//  Coop temperature & humidity readings (conditions affect behavior).
//

import SwiftUI

struct EnvironmentView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showAdd = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Environment",
                       subtitle: "Temperature & humidity",
                       systemIcon: "thermometer",
                       trailing: AnyView(CircleIconButton(icon: "plus") { showAdd = true }))

            if let latest = store.latestEnvironment {
                HStack(spacing: 12) {
                    StatTile(title: "Latest temp", value: settings.temperatureString(latest.temperatureC),
                             icon: "thermometer", color: tempColor(latest.temperatureC))
                    StatTile(title: "Humidity", value: "\(Int(latest.humidity))%",
                             icon: "drop.fill", color: humidityColor(latest.humidity))
                    StatTile(title: "Readings", value: "\(store.environment.count)",
                             icon: "list.bullet", color: Palette.blue)
                }
                .padding(.horizontal, 16)
            }

            // Comfort guidance
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Comfort guide")
                guideRow("Ideal temperature", settings.useCelsius ? "18–24°C" : "65–75°F", Palette.green)
                guideRow("Heat stress risk", settings.useCelsius ? "above 30°C" : "above 86°F", Palette.statusDanger)
                guideRow("Ideal humidity", "50–70%", Palette.green)
            }
            .cardStyle().padding(.horizontal, 16)

            if store.environment.isEmpty {
                EmptyStateView(icon: "thermometer",
                               title: "No readings yet",
                               message: "Log temperature and humidity to link conditions with behavior.",
                               actionTitle: "Add Reading") { showAdd = true }
            } else {
                VStack(spacing: 10) {
                    SectionHeader(title: "Readings").padding(.horizontal, 16)
                    ForEach(store.environment.sorted { $0.date > $1.date }) { reading in
                        DeletableCard(onDelete: { store.deleteEnvironment(reading) }) { row(reading) }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddEnvironmentView { toastMessage = "Reading saved" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func guideRow(_ title: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title).font(.app(13)).foregroundColor(Palette.textSecondary)
            Spacer()
            Text(value).font(.app(13, .semibold)).foregroundColor(Palette.textPrimary)
        }
    }

    private func row(_ r: EnvironmentReading) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(tempColor(r.temperatureC).opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: "thermometer").font(.app(16, .bold)).foregroundColor(tempColor(r.temperatureC))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(settings.temperatureString(r.temperatureC)) · \(Int(r.humidity))% RH")
                    .font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                Text("\(store.coopName(r.coopID)) · \(Format.relative(r.date))")
                    .font(.app(11)).foregroundColor(Palette.textMuted)
            }
            Spacer()
        }
        .cardStyle()
    }

    private func tempColor(_ c: Double) -> Color {
        if c >= 30 || c < 5 { return Palette.statusDanger }
        if c >= 27 || c < 12 { return Palette.statusRisk }
        return Palette.green
    }
    private func humidityColor(_ h: Double) -> Color {
        if h > 80 || h < 30 { return Palette.statusRisk }
        return Palette.green
    }
}

struct AddEnvironmentView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.presentationMode) private var presentationMode
    var onSaved: () -> Void

    @State private var coopID: UUID? = nil
    @State private var temperatureC: Double = 21
    @State private var humidity: Double = 60
    @State private var date = Date()
    @State private var notes = ""

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        coopPicker
                        SliderField(title: "Temperature (°C)", value: $temperatureC,
                                    range: -5...45, caption: "°C")
                        SliderField(title: "Humidity", value: $humidity, range: 0...100, caption: "%")
                        DateField(title: "Date & time", date: $date, components: [.date, .hourAndMinute])
                        AppTextEditor(title: "Notes", text: $notes)
                        PrimaryButton(title: "Save Reading", icon: "checkmark") { save() }
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle("Add Reading", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
            .onAppear { coopID = store.coops.first?.id }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var coopPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Coop (optional)").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            Menu {
                Button { coopID = nil } label: { Label("No coop", systemImage: "xmark") }
                ForEach(store.coops) { c in
                    Button { coopID = c.id } label: { Label(c.name, systemImage: "house.fill") }
                }
            } label: {
                HStack {
                    Text(store.coopName(coopID)).font(.app(15)).foregroundColor(Palette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.app(12, .semibold))
                        .foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.divider, lineWidth: 1))
            }
        }
    }

    private func save() {
        store.addEnvironment(EnvironmentReading(coopID: coopID, temperatureC: temperatureC,
                                                humidity: humidity, date: date, notes: notes))
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}
