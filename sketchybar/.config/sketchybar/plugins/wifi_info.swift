// Mesures Wi-Fi.
//   wifi_info            -> signal(dBm) débit(Mbit/s) canal bande norme
//   wifi_info force NOM  -> signal(dBm) du réseau NOM, ou rien s'il est hors de portée
//                           (recherche d'environ 4 s)
// Compiler : swiftc -O wifi_info.swift -o wifi_info
import CoreWLAN

guard let wifi = CWWiFiClient.shared().interface(), wifi.powerOn() else { exit(1) }
let args = CommandLine.arguments
if args.count == 3, args[1] == "force" {
    guard let best = try? wifi.scanForNetworks(withName: args[2]).map(\.rssiValue).max() else { exit(1) }
    print(best)
    exit(0)
}
guard let channel = wifi.wlanChannel() else { exit(1) }
let bands = [1: "2,4", 2: "5", 3: "6"]
let norms = [4: "4", 5: "5", 6: "6", 7: "7"]
print(wifi.rssiValue(), Int(wifi.transmitRate()), channel.channelNumber,
      bands[channel.channelBand.rawValue] ?? "?", norms[wifi.activePHYMode().rawValue] ?? "?")
