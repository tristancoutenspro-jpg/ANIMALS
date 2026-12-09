import { Controller } from "@hotwired/stimulus"

// Mapbox GL JS comes from Mapbox's own CDN, loaded once on the first visit of the page.
// (Not pinned in importmap: the jspm-repackaged build breaks Mapbox's tile worker.)
const MAPBOX_URL = "https://api.mapbox.com/mapbox-gl-js/v3.36.1/mapbox-gl"
let mapboxLoading = null

function loadMapbox() {
  if (window.mapboxgl) return Promise.resolve(window.mapboxgl)

  mapboxLoading ||= new Promise((resolve, reject) => {
    const css = Object.assign(document.createElement("link"), { rel: "stylesheet", href: `${MAPBOX_URL}.css` })
    const script = Object.assign(document.createElement("script"), { src: `${MAPBOX_URL}.js` })
    script.onload = () => resolve(window.mapboxgl)
    script.onerror = () => { mapboxLoading = null; reject(new Error("Mapbox could not load")) }
    document.head.append(css, script)
  })
  return mapboxLoading
}

// Clinics explorer (Planity-style): a Mapbox map with one marker per listed clinic.
// Tapping a marker shows the clinic's mini-card over the map.
// On a phone the map is hidden behind a "Map" button (toggle); on a wide screen it is
// always visible next to the list. The map is only built once its box is visible
// (Mapbox cannot size itself inside a hidden element).
export default class extends Controller {
  static targets = ["map", "preview", "toggle"]
  static values = { apiKey: String, markers: Array }

  connect() {
    this.buildMapIfVisible()
    // A phone turned sideways / a window widened can reveal the map: build it then
    this.resizeObserver = new ResizeObserver(() => this.buildMapIfVisible())
    this.resizeObserver.observe(this.element)
  }

  disconnect() {
    this.resizeObserver?.disconnect()
    // Free the WebGL context when Turbo leaves the page
    this.map?.remove()
    this.map = null
  }

  // Phone: list <-> full-screen map
  toggle() {
    const showMap = this.element.classList.toggle("is-map")
    this.toggleTarget.querySelector("span").textContent = showMap ? "Show list" : "Show map"
    this.toggleTarget.querySelector("i").className = `fa-solid ${showMap ? "fa-list" : "fa-map"}`
    if (!showMap) this.closePreview()

    this.buildMapIfVisible()
    this.map?.resize()
  }

  async buildMapIfVisible() {
    if (this.map || this.building || !this.hasMapTarget || this.mapTarget.offsetParent === null) return

    this.building = true
    try {
      if (!this.apiKeyValue) throw new Error("MAPBOX_API_KEY is missing")
      await loadMapbox()
    } catch (error) {
      this.mapTarget.innerHTML = `<p class="clinic-map__missing">Map unavailable: ${error.message}.</p>`
      return
    } finally {
      this.building = false
    }
    if (!this.element.isConnected) return // left the page while Mapbox was loading

    window.mapboxgl.accessToken = this.apiKeyValue
    this.map = new window.mapboxgl.Map({
      container: this.mapTarget,
      // Mapbox Standard, "faded" theme: soft grey streets with blue water and green
      // parks (close to Planity), no 3D buildings nor shop/transit labels to keep it calm
      style: "mapbox://styles/mapbox/standard",
      config: {
        basemap: {
          theme: "faded",
          lightPreset: "day",
          show3dObjects: false,
          showPointOfInterestLabels: false,
          showTransitLabels: false
        }
      },
      attributionControl: false // re-added compact below
    })

    this.map.addControl(
        new mapboxgl.GeolocateControl({
            positionOptions: {
                enableHighAccuracy: true
            },
            // When active the map will receive updates to the device's location as it changes.
            trackUserLocation: true,
            // Draw an arrow next to the location dot to indicate which direction the device is heading.
            showUserHeading: true
        })
    );
    this.map.addControl(new window.mapboxgl.AttributionControl({ compact: true }))
    this.map.addControl(new window.mapboxgl.NavigationControl({ showCompass: false }), "top-right")
    this.map.on("click", () => this.closePreview())

    this.addMarkers()
    this.fitToMarkers()
  }

  addMarkers() {
    this.pins = []
    this.markersValue.forEach((marker) => {
      // Custom pin: white round button with a small location icon
      const pin = document.createElement("button")
      pin.type = "button"
      pin.className = "clinic-pin"
      pin.innerHTML = '<i class="fa-solid fa-location-dot"></i>'
      pin.setAttribute("aria-label", "Show this clinic")
      pin.addEventListener("click", (event) => {
        event.stopPropagation() // the map click would close the preview right away
        this.select(marker, pin)
      })

      new window.mapboxgl.Marker({ element: pin, anchor: "bottom" })
        .setLngLat([marker.lng, marker.lat])
        .addTo(this.map)
      this.pins.push(pin)
    })
  }

  // Zoom so every clinic is on screen (a single clinic: fixed street-level zoom).
  // Full-screen phone map: extra room for the top bar + search + button and the bottom nav.
  fitToMarkers() {
    const bounds = new window.mapboxgl.LngLatBounds()
    this.markersValue.forEach((marker) => bounds.extend([marker.lng, marker.lat]))
    const padding = this.element.classList.contains("is-map")
      ? { top: 230, bottom: 120, left: 40, right: 40 }
      : 70
    this.map.fitBounds(bounds, { padding, maxZoom: 14, duration: 0 })
  }

  select(marker, pin) {
    this.pins.forEach((other) => other.classList.remove("is-selected"))
    pin.classList.add("is-selected")
    this.previewTarget.innerHTML = marker.info_html // server-rendered partial (clinics/_map_card)
    this.previewTarget.hidden = false
    this.map.easeTo({ center: [marker.lng, marker.lat] })
  }

  closePreview() {
    this.pins?.forEach((pin) => pin.classList.remove("is-selected"))
    this.previewTarget.hidden = true
  }
}
