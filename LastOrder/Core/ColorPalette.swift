import UIKit

/// Palet warna gelap kontras tinggi terkunci sesuai GDD Bagian 10.
enum ColorPalette {
    /// Latar dasar OLED hemat daya (#0B0D12)
    static let background = UIColor(hex: 0x0B0D12)
    /// Permukaan panel, kartu, arsip (#141821)
    static let panelSurface = UIColor(hex: 0x141821)
    /// Tepi panel standar (#283042)
    static let panelBorder = UIColor(hex: 0x283042)
    /// Tepi panel kontras tinggi untuk luar ruang (#3A465E)
    static let panelBorderHighContrast = UIColor(hex: 0x3A465E)
    /// Teks utama (#F2F4F8)
    static let textPrimary = UIColor(hex: 0xF2F4F8)
    /// Teks sekunder (#9BA4B5)
    static let textSecondary = UIColor(hex: 0x9BA4B5)
    /// Ancaman, panah niat, sekarat, kematian permanen (#FF3B4E)
    static let danger = UIColor(hex: 0xFF3B4E)
    /// Aman, jangkauan gerak, pemulihan (#2CE59B)
    static let safe = UIColor(hex: 0x2CE59B)
    /// Komandan aktif, perintah, peninggalan Tekad Pendahulu (#F5B700)
    static let commander = UIColor(hex: 0xF5B700)
    /// Taktis, jangkauan tembak, sinergi, pity counter (#38BDF8)
    static let tactical = UIColor(hex: 0x38BDF8)
    /// Peringatan menengah, goyah, kelelahan, Zona Api (#FF7A1A)
    static let warning = UIColor(hex: 0xFF7A1A)
    /// Netral / nonaktif (#4A5568)
    static let neutral = UIColor(hex: 0x4A5568)
    /// Dasar dan tepi petak Jurang (#050608)
    static let pit = UIColor(hex: 0x050608)
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
