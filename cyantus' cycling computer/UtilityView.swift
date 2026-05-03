//
//  UtilityView.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import SwiftData
import SwiftUI

struct UtilityView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BikePart.lastServiceDate, order: .reverse) private var bikeParts: [BikePart]
    @Query(sort: \UtilityTimer.createdAt, order: .forward) private var utilityTimers: [UtilityTimer]
    @State private var isShowingAddPart = false
    @State private var isShowingAddTimer = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header

                        sectionHeader("TIMERS")

                        if utilityTimers.isEmpty {
                            emptyTimerState
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(utilityTimers) { timer in
                                    UtilityTimerCard(
                                        timer: timer,
                                        deleteTimer: {
                                            delete(timer)
                                        },
                                        saveChanges: saveContext
                                    )
                                }
                            }
                        }

                        sectionHeader("CONSUMABLES")

                        if bikeParts.isEmpty {
                            emptyPartState
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(bikeParts) { part in
                                    BikePartCard(
                                        part: part,
                                        addMileage: { kilometers in
                                            addMileage(kilometers, to: part)
                                        },
                                        resetPart: {
                                            reset(part)
                                        },
                                        deletePart: {
                                            delete(part)
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Utility")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            isShowingAddTimer = true
                        } label: {
                            Label("Add Timer", systemImage: "timer")
                        }

                        Button {
                            isShowingAddPart = true
                        } label: {
                            Label("Add Part", systemImage: "wrench.and.screwdriver")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .tint(AppTheme.accent)
                    .accessibilityLabel("Add Utility Item")
                }
            }
            .sheet(isPresented: $isShowingAddPart) {
                AddBikePartView()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $isShowingAddTimer) {
                AddUtilityTimerView()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("CONSUMABLES")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(.white)

            Text("Track service intervals and ride nutrition reminders.")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .black, design: .rounded))
            .foregroundStyle(AppTheme.accent)
            .padding(.top, 4)
    }

    private var emptyTimerState: some View {
        VStack(spacing: 14) {
            Image(systemName: "timer")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(AppTheme.accent)

            VStack(spacing: 5) {
                Text("NO TIMERS")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text("Add a distance or time reminder for fuel, drink, or pacing.")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(AppTheme.mutedText)
            }

            Button {
                isShowingAddTimer = true
            } label: {
                Label("Add Timer", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(AppTheme.accent)
            .foregroundStyle(.black)
            .font(.system(size: 17, weight: .black, design: .rounded))
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var emptyPartState: some View {
        VStack(spacing: 16) {
            Image(systemName: "wrench.and.screwdriver.fill")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(AppTheme.accent)

            VStack(spacing: 6) {
                Text("NO PARTS")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text("Add your first chain or tire to begin tracking mileage.")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(AppTheme.mutedText)
            }

            Button {
                isShowingAddPart = true
            } label: {
                Label("Add Part", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(AppTheme.accent)
            .foregroundStyle(.black)
            .font(.system(size: 17, weight: .black, design: .rounded))
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func addMileage(_ kilometers: Double, to part: BikePart) {
        part.totalMileage += kilometers
        saveContext()
    }

    private func reset(_ part: BikePart) {
        part.totalMileage = 0
        part.lastServiceDate = Date()
        saveContext()
    }

    private func delete(_ part: BikePart) {
        modelContext.delete(part)
        saveContext()
    }

    private func delete(_ timer: UtilityTimer) {
        modelContext.delete(timer)
        saveContext()
    }

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            assertionFailure("Failed to save bike part changes: \(error)")
        }
    }
}

private struct UtilityTimerCard: View {
    let timer: UtilityTimer
    let deleteTimer: () -> Void
    let saveChanges: () -> Void

    private var targetText: String {
        switch timer.triggerMode {
        case .distance:
            "\(timer.targetDistanceKilometers.formatted(.number.precision(.fractionLength(1)))) KM"
        case .time:
            formatDuration(timer.targetDuration)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: timer.triggerMode == .distance ? "road.lanes" : "clock.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 4) {
                    Text(timer.name.uppercased())
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text("\(timer.triggerMode.title.uppercased()) / \(timer.repeats ? "REPEATS" : "ONCE")")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                }

                Spacer()

                Menu {
                    Button("Delete", role: .destructive, action: deleteTimer)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                }
            }

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("TRIGGER")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)

                    Text(targetText)
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.accent)
                        .monospacedDigit()
                }

                Spacer()

                Toggle("Enabled", isOn: Binding(
                    get: { timer.isEnabled },
                    set: { newValue in
                        timer.isEnabled = newValue
                        saveChanges()
                    }
                ))
                .labelsHidden()
                .tint(AppTheme.accent)
            }
        }
        .padding(16)
        .background(.white.opacity(timer.isEnabled ? 0.06 : 0.03))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(timer.isEnabled ? AppTheme.accent.opacity(0.22) : .white.opacity(0.1), lineWidth: 1)
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = max(Int(duration), 0)
        let hours = totalSeconds / 3_600
        let minutes = totalSeconds / 60 % 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }

        return String(format: "%02d:%02d", minutes, seconds)
    }
}

private struct BikePartCard: View {
    let part: BikePart
    let addMileage: (Double) -> Void
    let resetPart: () -> Void
    let deletePart: () -> Void

    private var progress: Double {
        guard part.threshold > 0 else { return 0 }
        return min(part.totalMileage / part.threshold, 1)
    }

    private var remainingMileage: Double {
        max(part.threshold - part.totalMileage, 0)
    }

    private var isNearThreshold: Bool {
        progress >= 0.85
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(part.name.uppercased())
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Serviced \(part.lastServiceDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                }

                Spacer()

                Menu {
                    Button("Reset mileage", action: resetPart)
                    Button("Delete", role: .destructive, action: deletePart)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ProgressView(value: progress)
                    .tint(isNearThreshold ? .red : AppTheme.accent)
                    .scaleEffect(x: 1, y: 1.6, anchor: .center)

                HStack(alignment: .firstTextBaseline) {
                    Text("\(part.totalMileage, format: .number.precision(.fractionLength(0)))")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(isNearThreshold ? .red : .white)

                    Text("/ \(part.threshold, format: .number.precision(.fractionLength(0))) KM")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)

                    Spacer()

                    Text("\(remainingMileage, format: .number.precision(.fractionLength(0))) KM LEFT")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(isNearThreshold ? .red : AppTheme.accent)
                        .monospacedDigit()
                }
            }

            HStack(spacing: 10) {
                mileageButton(title: "50", action: { addMileage(50) })
                mileageButton(title: "100", action: { addMileage(100) })
                mileageButton(title: "250", action: { addMileage(250) })
            }
        }
        .padding(16)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isNearThreshold ? Color.red.opacity(0.65) : AppTheme.accent.opacity(0.18), lineWidth: 1)
        }
    }

    private func mileageButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label("+\(title)", systemImage: "plus")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(AppTheme.accent)
        .font(.system(size: 13, weight: .black, design: .rounded))
    }
}

private struct AddBikePartView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name = ""
    @State private var totalMileageText = "0"
    @State private var thresholdText = "1000"
    @FocusState private var focusedField: Field?

    private enum Field {
        case name
        case totalMileage
        case threshold
    }

    private var totalMileage: Double {
        parseMileage(totalMileageText) ?? 0
    }

    private var threshold: Double {
        parseMileage(thresholdText) ?? 0
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && totalMileage >= 0
            && threshold > 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("NEW CONSUMABLE")
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .foregroundStyle(.white)

                            Text("Track mileage until the next service threshold.")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(AppTheme.mutedText)
                        }

                        VStack(spacing: 12) {
                            inputField(
                                title: "PART NAME",
                                placeholder: "Chain, rear tire, brake pads",
                                text: $name,
                                field: .name,
                                keyboardType: .default
                            )
                            .textInputAutocapitalization(.words)

                            inputField(
                                title: "CURRENT MILEAGE",
                                placeholder: "0",
                                text: $totalMileageText,
                                field: .totalMileage,
                                keyboardType: .decimalPad,
                                suffix: "KM"
                            )

                            inputField(
                                title: "SERVICE THRESHOLD",
                                placeholder: "1000",
                                text: $thresholdText,
                                field: .threshold,
                                keyboardType: .decimalPad,
                                suffix: "KM"
                            )
                        }

                        Button {
                            savePart()
                        } label: {
                            Label("Save Part", systemImage: "checkmark")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .tint(AppTheme.accent)
                        .foregroundStyle(.black)
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .disabled(!canSave)
                        .padding(.top, 4)
                    }
                    .padding(18)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .navigationTitle("Add Part")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        savePart()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private func inputField(
        title: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        keyboardType: UIKeyboardType,
        suffix: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.accent)

            HStack(spacing: 10) {
                TextField(placeholder, text: text)
                    .focused($focusedField, equals: field)
                    .keyboardType(keyboardType)
                    .autocorrectionDisabled()
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .tint(AppTheme.accent)

                if let suffix {
                    Text(suffix)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 54)
            .background(.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(focusedField == field ? AppTheme.accent.opacity(0.85) : .white.opacity(0.12), lineWidth: 1)
            }
        }
    }

    private func savePart() {
        let part = BikePart(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            totalMileage: totalMileage,
            threshold: threshold,
            lastServiceDate: Date()
        )

        modelContext.insert(part)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            assertionFailure("Failed to save bike part: \(error)")
        }
    }

    private func parseMileage(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

private struct AddUtilityTimerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name = ""
    @State private var triggerMode: UtilityTimerTriggerMode = .distance
    @State private var distanceText = "10"
    @State private var minutesText = "20"
    @State private var repeats = true
    @FocusState private var focusedField: Field?

    private enum Field {
        case name
        case distance
        case minutes
    }

    private var targetDistanceKilometers: Double {
        parseNumber(distanceText) ?? 0
    }

    private var targetDuration: TimeInterval {
        max((parseNumber(minutesText) ?? 0) * 60, 0)
    }

    private var canSave: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        switch triggerMode {
        case .distance:
            return hasName && targetDistanceKilometers > 0
        case .time:
            return hasName && targetDuration > 0
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("NEW TIMER")
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .foregroundStyle(.white)

                            Text("Create a ride reminder for fuel, drink, or pacing.")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(AppTheme.mutedText)
                        }

                        VStack(spacing: 12) {
                            inputField(
                                title: "TIMER NAME",
                                placeholder: "Gel, drink, salt",
                                text: $name,
                                field: .name,
                                keyboardType: .default
                            )
                            .textInputAutocapitalization(.words)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("TRIGGER MODE")
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(AppTheme.accent)

                                Picker("Trigger Mode", selection: $triggerMode) {
                                    ForEach(UtilityTimerTriggerMode.allCases) { mode in
                                        Text(mode.title).tag(mode)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .tint(AppTheme.accent)
                            }

                            if triggerMode == .distance {
                                inputField(
                                    title: "DISTANCE INTERVAL",
                                    placeholder: "10",
                                    text: $distanceText,
                                    field: .distance,
                                    keyboardType: .decimalPad,
                                    suffix: "KM"
                                )
                            } else {
                                inputField(
                                    title: "TIME INTERVAL",
                                    placeholder: "20",
                                    text: $minutesText,
                                    field: .minutes,
                                    keyboardType: .decimalPad,
                                    suffix: "MIN"
                                )
                            }

                            Toggle(isOn: $repeats) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("REPEAT")
                                        .font(.system(size: 12, weight: .black, design: .rounded))
                                        .foregroundStyle(AppTheme.accent)

                                    Text("Trigger again at every interval during the ride.")
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundStyle(AppTheme.mutedText)
                                }
                            }
                            .tint(AppTheme.accent)
                            .padding(14)
                            .background(.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }

                        Button {
                            saveTimer()
                        } label: {
                            Label("Save Timer", systemImage: "checkmark")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .tint(AppTheme.accent)
                        .foregroundStyle(.black)
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .disabled(!canSave)
                        .padding(.top, 4)
                    }
                    .padding(18)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .navigationTitle("Add Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveTimer()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private func inputField(
        title: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        keyboardType: UIKeyboardType,
        suffix: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.accent)

            HStack(spacing: 10) {
                TextField(placeholder, text: text)
                    .focused($focusedField, equals: field)
                    .keyboardType(keyboardType)
                    .autocorrectionDisabled()
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .tint(AppTheme.accent)

                if let suffix {
                    Text(suffix)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 54)
            .background(.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(focusedField == field ? AppTheme.accent.opacity(0.85) : .white.opacity(0.12), lineWidth: 1)
            }
        }
    }

    private func saveTimer() {
        let timer = UtilityTimer(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            triggerMode: triggerMode,
            targetDistanceKilometers: targetDistanceKilometers,
            targetDuration: targetDuration,
            repeats: repeats,
            isEnabled: true,
            createdAt: Date()
        )

        modelContext.insert(timer)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            assertionFailure("Failed to save utility timer: \(error)")
        }
    }

    private func parseNumber(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

#Preview {
    UtilityView()
        .modelContainer(for: [BikePart.self, UtilityTimer.self], inMemory: true)
}
