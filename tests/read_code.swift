// Inspect a rendered test lobby locally without opening any URL.
import Foundation
import Vision

for file in CommandLine.arguments.dropFirst() {
    let image = URL(fileURLWithPath: file)
    let scan = VNDetectBarcodesRequest()
    scan.symbologies = [.qr]
    try VNImageRequestHandler(url: image).perform([scan])
    let values = (scan.results ?? []).compactMap { $0.payloadStringValue }
    let target = file.hasSuffix("-showlink.png") ? ["http://192.168.100.111:42886/#ABCD1234"] : []
    guard values == target else {
        print("FAIL", image.lastPathComponent, values.count)
        exit(1)
    }
    print("PASS", image.lastPathComponent, values.count)
}
