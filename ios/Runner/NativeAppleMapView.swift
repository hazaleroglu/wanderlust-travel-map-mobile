import Flutter
import MapKit
import UIKit

final class NativeAppleMapFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    NativeAppleMapView(
      frame: frame,
      viewId: viewId,
      arguments: args as? [String: Any] ?? [:],
      messenger: messenger
    )
  }
}

private final class WanderlustAnnotation: MKPointAnnotation {
  let placeId: String
  let hue: CGFloat
  let iconName: String
  let favorite: Bool
  let visited: Bool
  let clusterable: Bool

  init(
    placeId: String,
    hue: CGFloat,
    iconName: String,
    favorite: Bool,
    visited: Bool,
    clusterable: Bool
  ) {
    self.placeId = placeId
    self.hue = hue
    self.iconName = iconName
    self.favorite = favorite
    self.visited = visited
    self.clusterable = clusterable
    super.init()
  }
}

private final class WanderlustRoutePolyline: MKPolyline {
  var routeColor = UIColor.systemCyan

  convenience init(
    coordinates: UnsafePointer<CLLocationCoordinate2D>,
    count: Int,
    color: UIColor
  ) {
    self.init(coordinates: coordinates, count: count)
    routeColor = color
  }
}

final class NativeAppleMapView: NSObject, FlutterPlatformView, MKMapViewDelegate,
  UIGestureRecognizerDelegate
{
  private let mapView: MKMapView
  private let channel: FlutterMethodChannel

  init(
    frame: CGRect,
    viewId: Int64,
    arguments: [String: Any],
    messenger: FlutterBinaryMessenger
  ) {
    mapView = MKMapView(frame: frame)
    channel = FlutterMethodChannel(
      name: "wanderlust/native_apple_map_\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    mapView.delegate = self
    mapView.mapType = .standard
    mapView.pointOfInterestFilter = .includingAll
    mapView.showsCompass = true
    mapView.showsUserLocation = true
    mapView.isPitchEnabled = true
    mapView.isRotateEnabled = true

    let mapTapRecognizer = UITapGestureRecognizer(
      target: self,
      action: #selector(handleMapTap(_:))
    )
    mapTapRecognizer.cancelsTouchesInView = false
    mapTapRecognizer.delegate = self
    mapView.addGestureRecognizer(mapTapRecognizer)

    let latitude = arguments["latitude"] as? Double ?? 36.6217
    let longitude = arguments["longitude"] as? Double ?? 29.1164
    let zoom = arguments["zoom"] as? Double ?? 5
    setCamera(latitude: latitude, longitude: longitude, zoom: zoom, animated: false)
    setMarkers(arguments["markers"] as? [[String: Any]] ?? [])
    setRoute(arguments["route"] as? [String: Any] ?? [:], animated: false)

    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "moveCamera":
        guard let values = call.arguments as? [String: Any] else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        self?.setCamera(
          latitude: values["latitude"] as? Double ?? 0,
          longitude: values["longitude"] as? Double ?? 0,
          zoom: values["zoom"] as? Double ?? 5,
          animated: true
        )
        result(nil)
      case "setMarkers":
        self?.setMarkers(call.arguments as? [[String: Any]] ?? [])
        result(nil)
      case "setRoute":
        self?.setRoute(call.arguments as? [String: Any] ?? [:], animated: true)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { mapView }

  private func setCamera(latitude: Double, longitude: Double, zoom: Double, animated: Bool) {
    let longitudeDelta = 360 / pow(2, zoom)
    let span = MKCoordinateSpan(
      latitudeDelta: longitudeDelta * 1.35,
      longitudeDelta: longitudeDelta
    )
    mapView.setRegion(
      MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
        span: span
      ),
      animated: animated
    )
  }

  private func setMarkers(_ values: [[String: Any]]) {
    mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })
    let annotations = values.compactMap { value -> WanderlustAnnotation? in
      guard
        let id = value["id"] as? String,
        let latitude = value["latitude"] as? Double,
        let longitude = value["longitude"] as? Double
      else { return nil }

      let annotation = WanderlustAnnotation(
        placeId: id,
        hue: CGFloat(value["hue"] as? Double ?? 210) / 360,
        iconName: value["iconName"] as? String ?? "safari.fill",
        favorite: value["favorite"] as? Bool ?? false,
        visited: value["visited"] as? Bool ?? false,
        clusterable: value["clusterable"] as? Bool ?? true
      )
      annotation.coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
      annotation.title = value["title"] as? String
      annotation.subtitle = value["subtitle"] as? String
      return annotation
    }
    mapView.addAnnotations(annotations)
  }

  private func setRoute(_ value: [String: Any], animated: Bool) {
    mapView.removeOverlays(mapView.overlays)
    let segments = value["segments"] as? [[String: Any]] ?? []
    var routeRect = MKMapRect.null
    for segment in segments {
      let coordinates = (segment["coordinates"] as? [[String: Any]] ?? []).compactMap {
        item -> CLLocationCoordinate2D? in
        guard
          let latitude = item["latitude"] as? Double,
          let longitude = item["longitude"] as? Double
        else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
      }
      guard coordinates.count >= 2 else { continue }
      let route = WanderlustRoutePolyline(
        coordinates: coordinates,
        count: coordinates.count,
        color: color(from: segment["argb"] as? Int ?? 0xFF08CFE8)
      )
      mapView.addOverlay(route, level: .aboveRoads)
      routeRect = routeRect.union(route.boundingMapRect)
    }
    if value["fit"] as? Bool == true, !routeRect.isNull {
      let padding = value["padding"] as? [String: Any] ?? [:]
      mapView.setVisibleMapRect(
        routeRect,
        edgePadding: UIEdgeInsets(
          top: padding["top"] as? Double ?? 90,
          left: padding["left"] as? Double ?? 44,
          bottom: padding["bottom"] as? Double ?? 230,
          right: padding["right"] as? Double ?? 44
        ),
        animated: animated
      )
    }
  }

  func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
    guard let polyline = overlay as? WanderlustRoutePolyline else {
      return MKOverlayRenderer(overlay: overlay)
    }
    let renderer = MKPolylineRenderer(polyline: polyline)
    renderer.strokeColor = polyline.routeColor
    renderer.lineWidth = 5
    renderer.lineJoin = .round
    renderer.lineCap = .round
    return renderer
  }

  private func color(from argb: Int) -> UIColor {
    UIColor(
      red: CGFloat((argb >> 16) & 0xFF) / 255,
      green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: CGFloat((argb >> 24) & 0xFF) / 255
    )
  }

  func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
    if let cluster = annotation as? MKClusterAnnotation {
      let identifier = "wanderlust-cluster"
      let view = (mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
        as? WanderlustClusterView) ?? WanderlustClusterView(annotation: cluster, reuseIdentifier: identifier)
      view.annotation = cluster
      view.canShowCallout = false
      view.displayPriority = .required
      view.configure(with: cluster)
      return view
    }
    guard let annotation = annotation as? WanderlustAnnotation else { return nil }
    let identifier = "wanderlust-pin"
    let view = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
      ?? MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
    view.annotation = annotation
    view.canShowCallout = false
    view.clusteringIdentifier = annotation.clusterable ? "wanderlust-place" : nil
    view.displayPriority = .defaultHigh
    view.image = markerImage(for: annotation)
    view.centerOffset = CGPoint(x: 0, y: -28)
    return view
  }

  private func markerImage(for annotation: WanderlustAnnotation) -> UIImage {
    let size = CGSize(width: 60, height: 70)
    let renderer = UIGraphicsImageRenderer(size: size)
    return renderer.image { context in
      let graphics = context.cgContext
      let accent = UIColor(
        hue: annotation.hue,
        saturation: 0.82,
        brightness: 0.92,
        alpha: 1
      )

      graphics.setShadow(offset: CGSize(width: 0, height: 3), blur: 5, color: UIColor.black.withAlphaComponent(0.35).cgColor)
      accent.setFill()
      let tail = UIBezierPath()
      tail.move(to: CGPoint(x: 24, y: 49))
      tail.addLine(to: CGPoint(x: 30, y: 67))
      tail.addLine(to: CGPoint(x: 36, y: 49))
      tail.close()
      tail.fill()
      UIBezierPath(ovalIn: CGRect(x: 5, y: 2, width: 50, height: 50)).fill()

      graphics.setShadow(offset: .zero, blur: 0, color: nil)
      UIColor(red: 0.067, green: 0.094, blue: 0.153, alpha: 1).setFill()
      UIBezierPath(ovalIn: CGRect(x: 10, y: 7, width: 40, height: 40)).fill()

      if let symbol = UIImage(systemName: annotation.iconName)?.withTintColor(.white, renderingMode: .alwaysOriginal) {
        symbol.draw(in: CGRect(x: 20, y: 17, width: 20, height: 20))
      } else if annotation.iconName == "scuba.mask.fill" {
        // `scuba.mask.fill` is unavailable on older supported iOS versions.
        // Keep the category recognizable instead of rendering an empty marker.
        let mask = "🤿" as NSString
        mask.draw(
          in: CGRect(x: 17, y: 13, width: 26, height: 28),
          withAttributes: [.font: UIFont.systemFont(ofSize: 21)]
        )
      } else if annotation.iconName == "figure.surfing",
                let fallback = UIImage(systemName: "water.waves")?.withTintColor(.white, renderingMode: .alwaysOriginal) {
        fallback.draw(in: CGRect(x: 20, y: 17, width: 20, height: 20))
      }

      if annotation.favorite || annotation.visited {
        let badgeRect = CGRect(x: 42, y: 0, width: 18, height: 18)
        UIColor.white.setFill()
        UIBezierPath(ovalIn: badgeRect).fill()
        let badgeColor = annotation.visited
          ? UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1)
          : UIColor(red: 1.00, green: 0.42, blue: 0.42, alpha: 1)
        badgeColor.setFill()
        UIBezierPath(ovalIn: badgeRect.insetBy(dx: 2, dy: 2)).fill()
        let badgeName = annotation.visited ? "checkmark" : "heart.fill"
        UIImage(systemName: badgeName)?
          .withTintColor(.white, renderingMode: .alwaysOriginal)
          .draw(in: CGRect(x: 47, y: 5, width: 8, height: 8))
      }
    }
  }

  func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
    if let cluster = view.annotation as? MKClusterAnnotation {
      mapView.deselectAnnotation(cluster, animated: false)
      expandCluster(cluster)
      return
    }
    guard let annotation = view.annotation as? WanderlustAnnotation else { return }
    channel.invokeMethod("markerTapped", arguments: annotation.placeId)
  }

  private func expandCluster(_ cluster: MKClusterAnnotation) {
    let coordinates = cluster.memberAnnotations.map(\.coordinate)
    guard let first = coordinates.first else { return }

    let minimumLatitude = coordinates.map(\.latitude).min() ?? first.latitude
    let maximumLatitude = coordinates.map(\.latitude).max() ?? first.latitude
    let minimumLongitude = coordinates.map(\.longitude).min() ?? first.longitude
    let maximumLongitude = coordinates.map(\.longitude).max() ?? first.longitude
    let latitudeDelta = maximumLatitude - minimumLatitude
    let longitudeDelta = maximumLongitude - minimumLongitude

    if latitudeDelta < 0.00001 && longitudeDelta < 0.00001 {
      mapView.setRegion(
        MKCoordinateRegion(
          center: first,
          span: MKCoordinateSpan(latitudeDelta: 0.002, longitudeDelta: 0.002)
        ),
        animated: true
      )
      return
    }

    mapView.showAnnotations(cluster.memberAnnotations, animated: true)
  }

  @objc private func handleMapTap(_ recognizer: UITapGestureRecognizer) {
    let point = recognizer.location(in: mapView)
    let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
    channel.invokeMethod(
      "mapTapped",
      arguments: ["latitude": coordinate.latitude, "longitude": coordinate.longitude]
    )
  }

  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldReceive touch: UITouch
  ) -> Bool {
    var touchedView: UIView? = touch.view
    while let view = touchedView {
      if view is MKAnnotationView { return false }
      touchedView = view.superview
    }
    return true
  }

  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
  ) -> Bool {
    true
  }
}

/// A cluster bubble in the app's navy with a thin ring in its most common
/// category's colour, sized by how many places it holds. Underneath, a navy
/// pill carries MapKit's own cluster title and subtitle
/// ("Yuvarlakçay Doğa Parkı", "+13 tane daha").
private final class WanderlustClusterView: MKAnnotationView {
  private static let navy = UIColor(red: 0x10 / 255, green: 0x2B / 255, blue: 0x45 / 255, alpha: 1)
  private static let cyan = UIColor(red: 0x08 / 255, green: 0xCF / 255, blue: 0xE8 / 255, alpha: 1)
  private static let ink = UIColor(red: 0xF1 / 255, green: 0xF5 / 255, blue: 0xF9 / 255, alpha: 1)

  private let pill = UIView()
  private let titleLabel = UILabel()
  private let subtitleLabel = UILabel()

  override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    clipsToBounds = false
    pill.backgroundColor = Self.navy
    pill.layer.cornerRadius = 9
    pill.layer.shadowColor = UIColor.black.cgColor
    pill.layer.shadowOpacity = 0.25
    pill.layer.shadowRadius = 3
    pill.layer.shadowOffset = CGSize(width: 0, height: 1)
    addSubview(pill)
    // One line each, so a long title is shortened instead of pushing the
    // "+N tane daha" line out.
    for label in [titleLabel, subtitleLabel] {
      label.numberOfLines = 1
      label.lineBreakMode = .byTruncatingTail
      label.textAlignment = .center
      pill.addSubview(label)
    }
    titleLabel.font = .systemFont(ofSize: 11, weight: .semibold)
    titleLabel.textColor = Self.ink
    subtitleLabel.font = .systemFont(ofSize: 11, weight: .medium)
    subtitleLabel.textColor = Self.cyan
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func configure(with cluster: MKClusterAnnotation) {
    let members = cluster.memberAnnotations.compactMap { $0 as? WanderlustAnnotation }
    let count = cluster.memberAnnotations.count
    // log2 keeps big clusters from swallowing the map: 2 → 34pt, 10 → 45pt,
    // 100 → 60pt, capped at 64pt.
    let diameter = min(64, 28 + 6.5 * log2(CGFloat(max(count, 2))))
    image = Self.bubble(count: count, diameter: diameter, ring: Self.dominantColor(of: members))
    centerOffset = .zero

    titleLabel.text = cluster.title
    subtitleLabel.text = cluster.subtitle
    let padding: CGFloat = 8
    let lineHeight: CGFloat = 14
    let textWidth = min(
      150 - padding * 2,
      max(titleLabel.intrinsicContentSize.width, subtitleLabel.intrinsicContentSize.width)
    )
    let pillWidth = textWidth + padding * 2
    pill.frame = CGRect(x: (diameter - pillWidth) / 2, y: diameter + 3, width: pillWidth, height: lineHeight * 2 + 6)
    titleLabel.frame = CGRect(x: padding, y: 3, width: textWidth, height: lineHeight)
    subtitleLabel.frame = titleLabel.frame.offsetBy(dx: 0, dy: lineHeight)
    pill.isHidden = (cluster.title ?? "").isEmpty
  }

  /// The most common category's hue, softened so the ring reads as an accent.
  private static func dominantColor(of members: [WanderlustAnnotation]) -> UIColor {
    var counts: [Int: Int] = [:]
    for member in members {
      counts[Int((member.hue * 360).rounded()), default: 0] += 1
    }
    guard let hue = counts.max(by: { $0.value < $1.value })?.key else {
      return cyan
    }
    return UIColor(hue: CGFloat(hue) / 360, saturation: 0.6, brightness: 0.97, alpha: 1)
  }

  private static func bubble(count: Int, diameter: CGFloat, ring: UIColor) -> UIImage {
    let size = CGSize(width: diameter, height: diameter)
    return UIGraphicsImageRenderer(size: size).image { context in
      let graphics = context.cgContext
      let rect = CGRect(origin: .zero, size: size)
      graphics.setShadow(offset: CGSize(width: 0, height: 2), blur: 4, color: UIColor.black.withAlphaComponent(0.3).cgColor)
      ring.setFill()
      UIBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2)).fill()
      graphics.setShadow(offset: .zero, blur: 0, color: nil)
      navy.setFill()
      let ringWidth = max(3, diameter * 0.07)
      UIBezierPath(ovalIn: rect.insetBy(dx: 2 + ringWidth, dy: 2 + ringWidth)).fill()

      let text = "\(count)" as NSString
      let attributes: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: max(12, diameter * 0.32), weight: .bold),
        .foregroundColor: ink,
      ]
      let textSize = text.size(withAttributes: attributes)
      text.draw(
        at: CGPoint(x: (diameter - textSize.width) / 2, y: (diameter - textSize.height) / 2),
        withAttributes: attributes
      )
    }
  }
}
