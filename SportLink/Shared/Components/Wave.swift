//
//  SwiftUIView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-09.
//

import SwiftUI

struct Wave: Shape {
    var inverted: Bool = false
    
    var c1x: CGFloat = 0.6
    var c1y: CGFloat = 1.4
    var c2x: CGFloat = 0.3
    var c2y: CGFloat = -1.2
    
    let debugPoints: Bool
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let amplitude = rect.width * 0.2
        
        let baseline = inverted ? rect.minY : rect.maxY
        let direction: CGFloat = inverted ? -1 : 1
        
        if inverted {
            path.move(to: CGPoint(x: rect.minX, y: baseline))
            path.addLine(to: CGPoint(x: rect.maxX, y: baseline))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        } else {
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: baseline))
        }

        path.addCurve(
            to: inverted
                ? CGPoint(x: rect.minX, y: rect.maxY)
                : CGPoint(x: rect.minX, y: baseline),
            control1: CGPoint(
                x: rect.maxX * c1x,
                y: baseline + direction * amplitude * c1y
            ),
            control2: CGPoint(
                x: rect.maxX * c2x,
                y: baseline + direction * amplitude * c2y
            )
        )
        
        path.closeSubpath()
        return path
    }
}


struct WaveDebugOverlay: View {
    let height: CGFloat
    
    let c1x: CGFloat
    let c1y: CGFloat
    let c2x: CGFloat
    let c2y: CGFloat

    var body: some View {
        GeometryReader { geo in
            let rect = geo.frame(in: .local)
            let start = CGPoint(x: rect.maxX, y: height) // curve starts at bottom-right
            let end = CGPoint(x: rect.minX, y: height)   // ends at bottom-left
            let control1 = CGPoint(x: rect.maxX * c1x, y: height * c1y)
            let control2 = CGPoint(x: rect.maxX * c2x, y: height * c2y)

            ZStack {
                // Guide lines
                Path { p in
                    p.move(to: start)
                    p.addLine(to: control1)
                    p.move(to: start)
                    p.addLine(to: control2)
                    p.move(to: control1)
                    p.addLine(to: end)
                    p.move(to: control2)
                    p.addLine(to: end)
                }
                .stroke(Color.yellow.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

                // Start point (bottom-right)
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                    .position(start)

                // End point (bottom-left)
                Circle()
                    .fill(Color.blue)
                    .frame(width: 8, height: 8)
                    .position(end)

                // Control point 1
                Circle()
                    .fill(Color.yellow)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color.black, lineWidth: 1))
                    .position(control1)

                // Control point 2
                Circle()
                    .fill(Color.orange)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color.black, lineWidth: 1))
                    .position(control2)
            }
        }
    }
}

struct WavesArtView: View {
    let height: Double
    
    var body: some View {
        let wave = Wave(debugPoints: true)
        
        ZStack {
            wave
                .fill(.red)
                .frame(height: height)
                .scaleEffect(0.3)

            Image("abstract-contour")
                .renderingMode(.template)
                .rotationEffect(.degrees(90))
                .scaleEffect(0.55)
                .foregroundStyle(.white)
                .mask(
                    wave
                        .frame(height: height)
                        .scaleEffect(0.3)
                )
                .opacity(0.6)
        }
        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
    }
}

struct WavesArtViewPreview: View {
    var contentHeight: CGFloat = 400

    var body: some View {
        let wave = Wave(inverted: true, debugPoints: true)
        
        ZStack {
            VStack {
                wave
                    .fill(Color(hex: "#E26578"))
                    .frame(height: contentHeight)
                    //.background(Color.black)
                    .overlay {
                        WaveDebugOverlay(
                            height: contentHeight,
                            c1x: wave.c1x,
                            c1y: wave.c1y,
                            c2x: wave.c2x,
                            c2y: wave.c2y
                        )
                    }
                
                Spacer()
            }
            .ignoresSafeArea(edges: .top)
            
            VStack {
                VStack(spacing: 0) {
                    VStack { }
                        .frame(height: contentHeight)
                    
                    VStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("sign_in".localizedFirstCapitalized)
                                .font(.largeTitle.weight(.bold))
                                
                            Rectangle()
                                .frame(width: 80, height: 2)
                                .foregroundStyle(Color(hex: "#E26578"))
                        }
                        .padding(.leading, 30)
                        
                        Text("here".localizedFirstCapitalized)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(
                    Rectangle()
                        .stroke(.blue, lineWidth: 4)
                )
                .ignoresSafeArea(edges: .top)
                
                Spacer()
            }
        }
    }
}

extension View {
    @inlinable
    public func reverseMask<Mask: View>(alignment: Alignment = .center, @ViewBuilder _ mask: () -> Mask) -> some View {
        self.mask(
            Rectangle()
                .overlay(alignment: alignment) {
                    mask()
                        .blendMode(.destinationOut)
                }
        )
    }
}

struct Wave_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            waveView
                .overlay {
                    Image("topographic-map")
                        .resizable()
                        .scaledToFill()
                        .rotationEffect(.degrees(90))
                        .scaleEffect(0.8)
                }
            
            
            Color.customBackground
                    .reverseMask { waveView }
            
            Text("lol".localizedFirstCapitalized)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    @ViewBuilder
    private static var waveView: some View {
        let wave = Wave(debugPoints: false)
        
        VStack {
            wave
                .fill(.defaultColourPrimary)
                .frame(height: 300)
            Spacer()
        }
    }
}
