//
//  LoadingView.swift
//  DailyAdventure
//
//  Created by Henrique Bernardes on 19/04/26.
//
//  A cena do ícone ganhando vida: as colinas sobem, a trilha aparece ponto a ponto
//  e a estrela acende no topo. Os pontos da trilha fazem o papel de indicador de carregamento.
//

import SwiftUI

struct LoadingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var hillsRisen = false
    @State private var visibleDots = 0
    @State private var starLit = false

    var body: some View {
        ZStack {
            AnimatedBackgroundView()

            VStack(spacing: Theme.Spacing.large) {
                TrailScene(hillsRisen: hillsRisen, visibleDots: visibleDots, starLit: starLit)
                    .frame(width: 200, height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 45, style: .continuous))
                    .shadow(color: Theme.ink.opacity(0.15), radius: 20, y: 10)
                    .accessibilityHidden(true)

                Text(verbatim: "DailyAdventure")
                    .font(.screenTitleCompact)
                    .foregroundStyle(Theme.ink)
            }
            .opacity(appeared ? 1 : 0)
            .scaleEffect(appeared || reduceMotion ? 1 : 0.94)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Loading"))
        }
        .task { await play() }
    }

    /// Sequência da animação (~1,9 s, dentro dos 2,5 s do carregamento).
    private func play() async {
        if reduceMotion {
            hillsRisen = true
            visibleDots = TrailScene.dotCount
            starLit = true
            withAnimation(.easeOut(duration: 0.3)) { appeared = true }
            return
        }

        withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { appeared = true }
        withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.1)) { hillsRisen = true }

        try? await Task.sleep(for: .milliseconds(550))
        for dot in 1...TrailScene.dotCount {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { visibleDots = dot }
            try? await Task.sleep(for: .milliseconds(110))
        }

        withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { starLit = true }
    }
}

// MARK: - Cena

/// A cena do ícone (colinas, trilha e estrela), desenhada no espaço 0–100 do ícone.
private struct TrailScene: View {
    let hillsRisen: Bool
    let visibleDots: Int
    let starLit: Bool

    /// Pontos da trilha, igualmente espaçados ao longo da curva (como o pontilhado do ícone).
    private static let dots: [CGPoint] = TrailCurve.evenlySpacedPoints(spacing: 9.1)
    static var dotCount: Int { dots.count }

    // Cores do ícone, nas versões clara e escura.
    private let sky = Color(light: "FBF6E3", dark: "011936")
    private let glow = Color(light: "C6C7E5", dark: "243872")
    private let hillBack = Color(light: "AFDEB6", dark: "14404A")
    private let hillFront = Color(light: "4CAF82", dark: "1F5A52")
    private let trail = Color(light: "1D3550", dark: "EAF1F8")

    var body: some View {
        GeometryReader { geo in
            let unit = geo.size.width / 100

            ZStack(alignment: .topLeading) {
                sky

                Circle()
                    .fill(glow)
                    .frame(width: 80 * unit, height: 80 * unit)
                    .position(x: 96 * unit, y: 4 * unit)

                // Colinas sobem de baixo, a de trás um pouco depois.
                HillShape(start: CGPoint(x: 0, y: 66), mid: CGPoint(x: 64, y: 64),
                          end: CGPoint(x: 128, y: 62), control: CGPoint(x: 32, y: 52))
                    .fill(hillBack)
                    .offset(y: hillsRisen ? 0 : 30 * unit)

                HillShape(start: CGPoint(x: -10, y: 82), mid: CGPoint(x: 70, y: 82),
                          end: CGPoint(x: 140, y: 80), control: CGPoint(x: 30, y: 70))
                    .fill(hillFront)
                    .offset(y: hillsRisen ? 0 : 22 * unit)

                ForEach(Array(Self.dots.enumerated()), id: \.offset) { index, point in
                    let shown = index < visibleDots
                    Circle()
                        .fill(trail)
                        .frame(width: 5.5 * unit, height: 5.5 * unit)
                        .scaleEffect(shown ? 1 : 0.2)
                        .opacity(shown ? 1 : 0)
                        .position(x: point.x * unit, y: point.y * unit)
                }

                // Brilho suave atrás da estrela quando ela acende.
                Circle()
                    .fill(Theme.goldComplete.opacity(0.35))
                    .frame(width: 34 * unit, height: 34 * unit)
                    .blur(radius: 5 * unit)
                    .scaleEffect(starLit ? 1 : 0.2)
                    .opacity(starLit ? 1 : 0)
                    .position(x: 72 * unit, y: 31 * unit)

                Image(systemName: "star.fill")
                    .font(.system(size: 30 * unit))
                    .foregroundStyle(Theme.goldComplete)
                    .scaleEffect(starLit ? 1 : 0.3)
                    .rotationEffect(.degrees(starLit ? 0 : -40))
                    .opacity(starLit ? 1 : 0)
                    .position(x: 72 * unit, y: 31 * unit)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// Colina: duas curvas quadráticas suaves (a segunda espelha a primeira) fechadas até o rodapé.
private struct HillShape: Shape {
    let start: CGPoint
    let mid: CGPoint
    let end: CGPoint
    let control: CGPoint

    func path(in rect: CGRect) -> Path {
        let u = rect.width / 100
        func p(_ pt: CGPoint) -> CGPoint { CGPoint(x: pt.x * u, y: pt.y * u) }
        let mirrored = CGPoint(x: 2 * mid.x - control.x, y: 2 * mid.y - control.y)

        var path = Path()
        path.move(to: p(start))
        path.addQuadCurve(to: p(mid), control: p(control))
        path.addQuadCurve(to: p(end), control: p(mirrored))
        path.addLine(to: p(CGPoint(x: end.x, y: 130)))
        path.addLine(to: p(CGPoint(x: start.x, y: 130)))
        path.closeSubpath()
        return path
    }
}

/// A curva da trilha do ícone: M18 94 C34 88, 40 80, 50 72 S 62 60, 66 50.
private enum TrailCurve {
    static let segments: [(CGPoint, CGPoint, CGPoint, CGPoint)] = [
        (CGPoint(x: 18, y: 94), CGPoint(x: 34, y: 88), CGPoint(x: 40, y: 80), CGPoint(x: 50, y: 72)),
        (CGPoint(x: 50, y: 72), CGPoint(x: 60, y: 64), CGPoint(x: 62, y: 60), CGPoint(x: 66, y: 50)),
    ]

    static func point(on s: (CGPoint, CGPoint, CGPoint, CGPoint), at t: CGFloat) -> CGPoint {
        let mt = 1 - t
        let a = mt * mt * mt, b = 3 * mt * mt * t, c = 3 * mt * t * t, d = t * t * t
        return CGPoint(x: a * s.0.x + b * s.1.x + c * s.2.x + d * s.3.x,
                       y: a * s.0.y + b * s.1.y + c * s.2.y + d * s.3.y)
    }

    /// Amostra a curva e devolve pontos a cada `spacing` unidades de comprimento.
    static func evenlySpacedPoints(spacing: CGFloat) -> [CGPoint] {
        var samples: [CGPoint] = []
        for segment in segments {
            for i in 0...200 {
                samples.append(point(on: segment, at: CGFloat(i) / 200))
            }
        }
        var result = [samples[0]]
        var travelled: CGFloat = 0
        for (prev, next) in zip(samples, samples.dropFirst()) {
            travelled += hypot(next.x - prev.x, next.y - prev.y)
            if travelled >= spacing {
                result.append(next)
                travelled = 0
            }
        }
        return result
    }
}

#Preview {
    LoadingView()
}
