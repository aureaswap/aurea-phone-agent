import SwiftUI

/// Build 78: 公式SNS section for the menu sheet.
/// Brand marks are the real Simple Icons official paths
/// (masters: aurea-brand/social/{x,telegram,instagram}.svg,
/// 24x24 viewBox) converted to SwiftUI Path commands, so
/// no binary asset is needed. Tapping a row opens the
/// official account in the external browser / app.
struct AureaOfficialSocialSection: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {

            ForEach(AureaOfficialSocial.links,
                    id: \.accessibilityIdentifier) { link in
                Button {
                    if let url = link.url { openURL(url) }
                } label: {
                    HStack(spacing: 12) {
                        AureaSocialMark(platform: link.platform)
                            .frame(width: 28, height: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(link.title)
                                .font(.body)
                                .foregroundStyle(Theme.ink)
                            Text(link.note)
                                .font(.caption)
                                .foregroundStyle(Theme.ink2)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.ink2)
                    }
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel(link.title)
                .accessibilityIdentifier(
                    link.accessibilityIdentifier)
            }
        } header: {
            Text(AureaOfficialSocial.sectionTitle)
        }
    }
}

/// One official brand mark, filled with the brand color
/// (X follows the ink color so it reads in both themes;
/// Instagram uses its official gradient).
struct AureaSocialMark: View {
    let platform: AureaOfficialSocial.Platform

    var body: some View {
        let shape = AureaSocialMarkShape(platform: platform)
        switch platform {
        case .x:
            shape.fill(Theme.ink,
                       style: FillStyle(eoFill: true))
        case .telegram:
            shape.fill(
                Color(red: 0x26 / 255, green: 0xA5 / 255,
                      blue: 0xE4 / 255),
                style: FillStyle(eoFill: true))
        case .instagram:
            shape.fill(
                LinearGradient(
                    colors: [
                        Color(red: 0xFE / 255,
                              green: 0xDA / 255,
                              blue: 0x75 / 255),
                        Color(red: 0xFA / 255,
                              green: 0x7E / 255,
                              blue: 0x1E / 255),
                        Color(red: 0xD6 / 255,
                              green: 0x29 / 255,
                              blue: 0x76 / 255),
                        Color(red: 0x96 / 255,
                              green: 0x2F / 255,
                              blue: 0xBF / 255),
                        Color(red: 0x4F / 255,
                              green: 0x5B / 255,
                              blue: 0xD5 / 255),
                    ],
                    startPoint: .bottomLeading,
                    endPoint: .topTrailing),
                style: FillStyle(eoFill: true))
        }
    }
}

struct AureaSocialMarkShape: Shape {
    let platform: AureaOfficialSocial.Platform

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let originX = rect.minX + (rect.width - side) / 2
        let originY = rect.minY + (rect.height - side) / 2
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: originX + x / 24 * side,
                    y: originY + y / 24 * side)
        }
        var p = Path()
        switch platform {

        case .x:
            p.move(to: pt(14.234, 10.162))
            p.addLine(to: pt(22.977, 0))
            p.addLine(to: pt(20.905, 0))
            p.addLine(to: pt(13.314, 8.824))
            p.addLine(to: pt(7.251, 0))
            p.addLine(to: pt(0.258, 0))
            p.addLine(to: pt(9.426, 13.343))
            p.addLine(to: pt(0.258, 24))
            p.addLine(to: pt(2.33, 24))
            p.addLine(to: pt(10.346, 14.682))
            p.addLine(to: pt(16.749, 24))
            p.addLine(to: pt(23.742, 24))
            p.closeSubpath()
            p.move(to: pt(11.397, 13.461))
            p.addLine(to: pt(10.468, 12.132))
            p.addLine(to: pt(3.076, 1.56))
            p.addLine(to: pt(6.258, 1.56))
            p.addLine(to: pt(12.223, 10.092))
            p.addLine(to: pt(13.152, 11.421))
            p.addLine(to: pt(20.906, 22.511))
            p.addLine(to: pt(17.724, 22.511))
            p.closeSubpath()
        case .telegram:
            p.move(to: pt(11.944, 0))
            p.addCurve(to: pt(0, 12), control1: pt(5.3385, 0.0308), control2: pt(-0.0001, 5.3944))
            p.addCurve(to: pt(12, 24), control1: pt(0, 18.6274), control2: pt(5.3726, 24))
            p.addCurve(to: pt(24, 12), control1: pt(18.6274, 24), control2: pt(24, 18.6274))
            p.addCurve(to: pt(12, 0), control1: pt(24, 5.3726), control2: pt(18.6274, 0))
            p.addCurve(to: pt(11.944, 0), control1: pt(11.9813, -0), control2: pt(11.9627, -0))
            p.closeSubpath()
            p.move(to: pt(16.906, 7.224))
            p.addCurve(to: pt(17.371, 7.364), control1: pt(17.006, 7.222), control2: pt(17.227, 7.247))
            p.addCurve(to: pt(17.542, 7.689), control1: pt(17.4667, 7.4471), control2: pt(17.5277, 7.5631))
            p.addCurve(to: pt(17.562, 8.161), control1: pt(17.558, 7.782), control2: pt(17.578, 7.995))
            p.addCurve(to: pt(16.202, 16.788), control1: pt(17.382, 10.059), control2: pt(16.6, 14.663))
            p.addCurve(to: pt(15.382, 18.018), control1: pt(16.034, 17.688), control2: pt(15.703, 17.989))
            p.addCurve(to: pt(13.482, 17.116), control1: pt(14.686, 18.083), control2: pt(14.157, 17.558))
            p.addCurve(to: pt(10.804, 15.316), control1: pt(12.426, 16.423), control2: pt(11.829, 15.992))
            p.addCurve(to: pt(11.062, 13.406), control1: pt(9.619, 14.536), control2: pt(10.387, 14.106))
            p.addCurve(to: pt(14.369, 10.176), control1: pt(11.239, 13.222), control2: pt(14.309, 10.429))
            p.addCurve(to: pt(14.313, 9.964), control1: pt(14.376, 10.144), control2: pt(14.383, 10.026))
            p.addCurve(to: pt(14.064, 9.94), control1: pt(14.243, 9.902), control2: pt(14.139, 9.923))
            p.addCurve(to: pt(9.003, 13.285), control1: pt(13.958, 9.964), control2: pt(12.271, 11.08))
            p.addCurve(to: pt(7.701, 13.765), control1: pt(8.523, 13.615), control2: pt(8.09, 13.775))
            p.addCurve(to: pt(5.836, 13.325), control1: pt(7.273, 13.757), control2: pt(6.449, 13.524))
            p.addCurve(to: pt(4.539, 12.536), control1: pt(5.084, 13.08), control2: pt(4.487, 12.951))
            p.addCurve(to: pt(5.432, 11.873), control1: pt(4.566, 12.32), control2: pt(4.864, 12.099))
            p.addCurve(to: pt(12.43, 8.859), control1: pt(8.93, 10.349), control2: pt(11.262, 9.344))
            p.addCurve(to: pt(16.906, 7.224), control1: pt(15.762, 7.473), control2: pt(16.455, 7.232))
            p.closeSubpath()
        case .instagram:
            p.move(to: pt(7.0301, 0.084))
            p.addCurve(to: pt(4.1191, 0.6474), control1: pt(5.7533, 0.1442), control2: pt(4.8814, 0.348))
            p.addCurve(to: pt(1.9963, 2.0351), control1: pt(3.3303, 0.9549), control2: pt(2.6616, 1.3674))
            p.addCurve(to: pt(0.6161, 4.1621), control1: pt(1.3311, 2.7028), control2: pt(0.9213, 3.3719))
            p.addCurve(to: pt(0.0641, 7.0761), control1: pt(0.3207, 4.9259), control2: pt(0.1205, 5.7986))
            p.addCurve(to: pt(0.0015, 12.0231), control1: pt(0.0077, 8.3536), control2: pt(-0.0048, 8.7643))
            p.addCurve(to: pt(0.084, 16.9704), control1: pt(0.0077, 15.2817), control2: pt(0.0221, 15.6902))
            p.addCurve(to: pt(0.6475, 19.8811), control1: pt(0.145, 18.2469), control2: pt(0.348, 19.1186))
            p.addCurve(to: pt(2.0355, 22.0039), control1: pt(0.9555, 20.67), control2: pt(1.3675, 21.3384))
            p.addCurve(to: pt(4.164, 23.3839), control1: pt(2.7034, 22.6694), control2: pt(3.372, 23.0782))
            p.addCurve(to: pt(7.0774, 23.9359), control1: pt(4.9272, 23.6789), control2: pt(5.8001, 23.88))
            p.addCurve(to: pt(12.0236, 23.9986), control1: pt(8.3547, 23.9919), control2: pt(8.7658, 24.0049))
            p.addCurve(to: pt(16.9714, 23.9172), control1: pt(15.2814, 23.9924), control2: pt(15.6916, 23.9779))
            p.addCurve(to: pt(19.8812, 23.3539), control1: pt(18.2514, 23.8565), control2: pt(19.1184, 23.652))
            p.addCurve(to: pt(22.004, 21.9658), control1: pt(20.6701, 23.0453), control2: pt(21.339, 22.6339))
            p.addCurve(to: pt(23.3835, 19.8374), control1: pt(22.669, 21.2976), control2: pt(23.0785, 20.628))
            p.addCurve(to: pt(23.9355, 16.925), control1: pt(23.6792, 19.0742), control2: pt(23.8801, 18.2014))
            p.addCurve(to: pt(23.9985, 11.977), control1: pt(23.9915, 15.6441), control2: pt(24.0047, 15.2352))
            p.addCurve(to: pt(23.9168, 7.0305), control1: pt(23.9922, 8.7187), control2: pt(23.9775, 8.3102))
            p.addCurve(to: pt(23.3535, 4.1188), control1: pt(23.8561, 5.7508), control2: pt(23.6528, 4.8818))
            p.addCurve(to: pt(21.9659, 1.996), control1: pt(23.0451, 3.3299), control2: pt(22.6335, 2.662))
            p.addCurve(to: pt(19.8378, 0.6165), control1: pt(21.2982, 1.33), control2: pt(20.628, 0.9208))
            p.addCurve(to: pt(16.9244, 0.0645), control1: pt(19.074, 0.321), control2: pt(18.2017, 0.1197))
            p.addCurve(to: pt(11.977, 0.0014), control1: pt(15.6471, 0.0093), control2: pt(15.236, -0.005))
            p.addCurve(to: pt(7.0301, 0.0839), control1: pt(8.718, 0.0076), control2: pt(8.31, 0.0215))
            p.move(to: pt(7.1703, 21.7771))
            p.addCurve(to: pt(4.9416, 21.3691), control1: pt(6.0003, 21.7262), control2: pt(5.365, 21.5318))
            p.addCurve(to: pt(3.5597, 20.4741), control1: pt(4.381, 21.1531), control2: pt(3.9816, 20.892))
            p.addCurve(to: pt(2.6597, 19.0961), control1: pt(3.1377, 20.0563), control2: pt(2.8786, 19.6555))
            p.addCurve(to: pt(2.2426, 16.8681), control1: pt(2.4953, 18.6727), control2: pt(2.2973, 18.0381))
            p.addCurve(to: pt(2.1636, 12.0201), control1: pt(2.1831, 15.6036), control2: pt(2.1706, 15.2239))
            p.addCurve(to: pt(2.2243, 7.1721), control1: pt(2.1566, 8.8164), control2: pt(2.1689, 8.4371))
            p.addCurve(to: pt(2.6323, 4.9439), control1: pt(2.2743, 6.0031), control2: pt(2.4699, 5.3671))
            p.addCurve(to: pt(3.5273, 3.5623), control1: pt(2.8483, 4.3826), control2: pt(3.1085, 3.9839))
            p.addCurve(to: pt(4.9056, 2.662), control1: pt(3.9461, 3.1406), control2: pt(4.3457, 2.8809))
            p.addCurve(to: pt(7.1326, 2.2449), control1: pt(5.3286, 2.4969), control2: pt(5.9631, 2.3006))
            p.addCurve(to: pt(11.9806, 2.1659), control1: pt(8.3981, 2.1849), control2: pt(8.7773, 2.1729))
            p.addCurve(to: pt(16.8301, 2.2267), control1: pt(15.1839, 2.1589), control2: pt(15.5641, 2.1709))
            p.addCurve(to: pt(19.0581, 2.6347), control1: pt(17.9991, 2.2775), control2: pt(18.6354, 2.4712))
            p.addCurve(to: pt(20.4397, 3.5297), control1: pt(19.6189, 2.8507), control2: pt(20.0181, 3.1101))
            p.addCurve(to: pt(21.3402, 4.9084), control1: pt(20.8614, 3.9491), control2: pt(21.1213, 4.3473))
            p.addCurve(to: pt(21.7571, 7.1347), control1: pt(21.5055, 5.3301), control2: pt(21.7019, 5.9644))
            p.addCurve(to: pt(21.8367, 11.9827), control1: pt(21.8173, 8.4002), control2: pt(21.831, 8.7797))
            p.addCurve(to: pt(21.7757, 16.8307), control1: pt(21.8425, 15.1857), control2: pt(21.8312, 15.5661))
            p.addCurve(to: pt(21.3677, 19.0601), control1: pt(21.7247, 18.0007), control2: pt(21.5307, 18.6362))
            p.addCurve(to: pt(20.4723, 20.4415), control1: pt(21.1517, 19.6205), control2: pt(20.8914, 20.0201))
            p.addCurve(to: pt(19.094, 21.3415), control1: pt(20.0533, 20.863), control2: pt(19.6542, 21.1226))
            p.addCurve(to: pt(16.8678, 21.7589), control1: pt(18.6716, 21.5064), control2: pt(18.0363, 21.7032))
            p.addCurve(to: pt(12.0185, 21.8379), control1: pt(15.6022, 21.8184), control2: pt(15.223, 21.8309))
            p.addCurve(to: pt(7.1705, 21.7771), control1: pt(8.814, 21.8449), control2: pt(8.436, 21.8319))
            p.move(to: pt(16.953, 5.5864))
            p.addCurve(to: pt(17.8443, 6.9154), control1: pt(16.954, 6.1689), control2: pt(17.3058, 6.6934))
            p.addCurve(to: pt(19.4131, 6.6003), control1: pt(18.3828, 7.1373), control2: pt(19.002, 7.013))
            p.addCurve(to: pt(19.7223, 5.0303), control1: pt(19.8242, 6.1877), control2: pt(19.9463, 5.568))
            p.addCurve(to: pt(18.39, 4.144), control1: pt(19.4983, 4.4926), control2: pt(18.9725, 4.1428))
            p.addCurve(to: pt(16.953, 5.5864), control1: pt(17.5949, 4.1457), control2: pt(16.9517, 4.7913))
            p.move(to: pt(5.8385, 12.012))
            p.addCurve(to: pt(12.0115, 18.1613), control1: pt(5.8452, 15.4152), control2: pt(8.6091, 18.1677))
            p.addCurve(to: pt(18.1621, 11.988), control1: pt(15.4141, 18.1548), control2: pt(18.1685, 15.3912))
            p.addCurve(to: pt(11.9881, 5.8382), control1: pt(18.1556, 8.5848), control2: pt(15.3911, 5.8315))
            p.addCurve(to: pt(5.8385, 12.012), control1: pt(8.5851, 5.8449), control2: pt(5.8321, 8.6092))
            p.move(to: pt(8, 12.0077))
            p.addCurve(to: pt(11.9921, 7.9998), control1: pt(7.9956, 9.7986), control2: pt(9.7829, 8.0042))
            p.addCurve(to: pt(16, 11.9918), control1: pt(14.2012, 7.9954), control2: pt(15.9956, 9.7827))
            p.addCurve(to: pt(12.008, 15.9998), control1: pt(16.0044, 14.201), control2: pt(14.2171, 15.9954))
            p.addCurve(to: pt(9.1771, 14.834), control1: pt(10.9471, 16.002), control2: pt(9.9287, 15.5827))
            p.addCurve(to: pt(8, 12.0077), control1: pt(8.4254, 14.0853), control2: pt(8.002, 13.0686))
        }
        return p
    }
}
