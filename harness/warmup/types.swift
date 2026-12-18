// Swift types for the warm-up harness: 30 structs and 5 classes that conform to WarmProbe, and 2 generic structs that
// do (left out by the warm-up: their metadata needs arguments). Nothing else here conforms to anything.
public protocol WarmProbe { static var probeName: String { get } }
public struct W0: WarmProbe { public static var probeName: String { "W0" } }
public struct W1: WarmProbe { public static var probeName: String { "W1" } }
public struct W2: WarmProbe { public static var probeName: String { "W2" } }
public struct W3: WarmProbe { public static var probeName: String { "W3" } }
public struct W4: WarmProbe { public static var probeName: String { "W4" } }
public struct W5: WarmProbe { public static var probeName: String { "W5" } }
public struct W6: WarmProbe { public static var probeName: String { "W6" } }
public struct W7: WarmProbe { public static var probeName: String { "W7" } }
public struct W8: WarmProbe { public static var probeName: String { "W8" } }
public struct W9: WarmProbe { public static var probeName: String { "W9" } }
public struct W10: WarmProbe { public static var probeName: String { "W10" } }
public struct W11: WarmProbe { public static var probeName: String { "W11" } }
public struct W12: WarmProbe { public static var probeName: String { "W12" } }
public struct W13: WarmProbe { public static var probeName: String { "W13" } }
public struct W14: WarmProbe { public static var probeName: String { "W14" } }
public struct W15: WarmProbe { public static var probeName: String { "W15" } }
public struct W16: WarmProbe { public static var probeName: String { "W16" } }
public struct W17: WarmProbe { public static var probeName: String { "W17" } }
public struct W18: WarmProbe { public static var probeName: String { "W18" } }
public struct W19: WarmProbe { public static var probeName: String { "W19" } }
public struct W20: WarmProbe { public static var probeName: String { "W20" } }
public struct W21: WarmProbe { public static var probeName: String { "W21" } }
public struct W22: WarmProbe { public static var probeName: String { "W22" } }
public struct W23: WarmProbe { public static var probeName: String { "W23" } }
public struct W24: WarmProbe { public static var probeName: String { "W24" } }
public struct W25: WarmProbe { public static var probeName: String { "W25" } }
public struct W26: WarmProbe { public static var probeName: String { "W26" } }
public struct W27: WarmProbe { public static var probeName: String { "W27" } }
public struct W28: WarmProbe { public static var probeName: String { "W28" } }
public struct W29: WarmProbe { public static var probeName: String { "W29" } }
public final class C0: WarmProbe { public static var probeName: String { "C0" } }
public final class C1: WarmProbe { public static var probeName: String { "C1" } }
public final class C2: WarmProbe { public static var probeName: String { "C2" } }
public final class C3: WarmProbe { public static var probeName: String { "C3" } }
public final class C4: WarmProbe { public static var probeName: String { "C4" } }
public struct G0<T>: WarmProbe { public static var probeName: String { "G0" } }
public struct G1<T>: WarmProbe { public static var probeName: String { "G1" } }
