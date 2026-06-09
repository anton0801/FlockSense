//
//  Charts.swift
//  FlockSense
//
//  Lightweight Shape-based charts (iOS 14 compatible).
//

import SwiftUI

// MARK: - Data point

struct ChartPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    var color: Color = Palette.green
}

// MARK: - Ring progress

struct RingProgress: View {
    var value: Double          // 0...1
    var color: Color = Palette.green
    var lineWidth: CGFloat = 12
    var label: String
    var caption: String

    @State private var animated: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(animated, 0), 1)))
                .stroke(
                    AngularGradient(gradient: Gradient(colors: [color.opacity(0.7), color]),
                                    center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text(label).font(.app(22, .bold)).foregroundColor(Palette.textPrimary)
                Text(caption).font(.app(11, .medium)).foregroundColor(Palette.textMuted)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.8)) { animated = value }
        }
        .onChange(of: value) { newValue in
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { animated = newValue }
        }
    }
}

// MARK: - Bar chart

struct BarChart: View {
    let points: [ChartPoint]
    var maxValue: Double? = nil
    var height: CGFloat = 150
    @State private var appear = false

    private var top: Double {
        let m = maxValue ?? (points.map { $0.value }.max() ?? 1)
        return m <= 0 ? 1 : m
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(points.enumerated()), id: \.element.id) { idx, p in
                VStack(spacing: 6) {
                    Text(shortValue(p.value))
                        .font(.app(10, .semibold))
                        .foregroundColor(Palette.textMuted)
                    GeometryReader { geo in
                        VStack {
                            Spacer(minLength: 0)
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(LinearGradient(colors: [p.color, p.color.opacity(0.6)],
                                                     startPoint: .top, endPoint: .bottom))
                                .frame(height: appear
                                       ? max(4, geo.size.height * CGFloat(p.value / top))
                                       : 0)
                        }
                    }
                    Text(p.label)
                        .font(.app(10, .medium))
                        .foregroundColor(Palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
        .frame(height: height)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.8).delay(0.05)) {
                appear = true
            }
        }
    }

    private func shortValue(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}

// MARK: - Line chart

struct LineChart: View {
    let points: [ChartPoint]
    var color: Color = Palette.blue
    var height: CGFloat = 160
    @State private var progress: CGFloat = 0

    private var values: [Double] { points.map { $0.value } }
    private var maxV: Double { (values.max() ?? 1) == 0 ? 1 : (values.max() ?? 1) }
    private var minV: Double { values.min() ?? 0 }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    // grid
                    ForEach(0..<4) { i in
                        let y = h * CGFloat(i) / 3
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: y))
                            p.addLine(to: CGPoint(x: w, y: y))
                        }.stroke(Palette.divider, lineWidth: 1)
                    }
                    // fill
                    fillPath(w: w, h: h)
                        .fill(LinearGradient(colors: [color.opacity(0.28), color.opacity(0.02)],
                                             startPoint: .top, endPoint: .bottom))
                    // line
                    linePath(w: w, h: h)
                        .trim(from: 0, to: progress)
                        .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    // dots
                    ForEach(Array(points.enumerated()), id: \.element.id) { idx, _ in
                        let pt = pointAt(idx, w: w, h: h)
                        Circle()
                            .fill(Palette.card)
                            .frame(width: 9, height: 9)
                            .overlay(Circle().stroke(color, lineWidth: 2.5))
                            .position(pt)
                            .opacity(progress >= 1 ? 1 : 0)
                    }
                }
            }
            .frame(height: height)
            HStack {
                ForEach(points) { p in
                    Text(p.label)
                        .font(.app(10, .medium))
                        .foregroundColor(Palette.textMuted)
                        .frame(maxWidth: .infinity)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0)) { progress = 1 }
        }
    }

    private func pointAt(_ idx: Int, w: CGFloat, h: CGFloat) -> CGPoint {
        guard points.count > 1 else { return CGPoint(x: w / 2, y: h / 2) }
        let x = w * CGFloat(idx) / CGFloat(points.count - 1)
        let range = maxV - minV
        let norm = range == 0 ? 0.5 : (values[idx] - minV) / range
        let y = h - CGFloat(norm) * h * 0.92 - h * 0.04
        return CGPoint(x: x, y: y)
    }

    private func linePath(w: CGFloat, h: CGFloat) -> Path {
        var path = Path()
        guard !points.isEmpty else { return path }
        path.move(to: pointAt(0, w: w, h: h))
        for i in 1..<points.count { path.addLine(to: pointAt(i, w: w, h: h)) }
        return path
    }

    private func fillPath(w: CGFloat, h: CGFloat) -> Path {
        var path = linePath(w: w, h: h)
        guard !points.isEmpty else { return path }
        path.addLine(to: CGPoint(x: w, y: h))
        path.addLine(to: CGPoint(x: 0, y: h))
        path.closeSubpath()
        return path
    }
}

// MARK: - Horizontal comparison bars

struct ComparisonBars: View {
    let points: [ChartPoint]
    @State private var appear = false
    private var top: Double { max(points.map { $0.value }.max() ?? 1, 1) }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(points) { p in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(p.label).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
                        Spacer()
                        Text(p.value == p.value.rounded()
                             ? String(Int(p.value)) : String(format: "%.1f", p.value))
                            .font(.app(13, .bold)).foregroundColor(Palette.textPrimary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.cardAlt).frame(height: 12)
                            Capsule()
                                .fill(LinearGradient(colors: [p.color, p.color.opacity(0.6)],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(width: appear ? geo.size.width * CGFloat(p.value / top) : 0,
                                       height: 12)
                        }
                    }
                    .frame(height: 12)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.8)) { appear = true }
        }
    }
}
