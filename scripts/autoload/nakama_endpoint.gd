extends RefCounted

const DEFAULT_URL := "https://ranger-outbreak.agrivet-ledger.workers.dev"
const RETIRED_URLS := [
	"https://mardi-interest-postal-memorabilia.trycloudflare.com",
	"https://bedrooms-value-expand-arch.trycloudflare.com",
	"https://arthritis-inquiry-variance-handheld.trycloudflare.com",
]


static func resolve(url: String) -> String:
	var cleaned := url.strip_edges().rstrip("/")
	return DEFAULT_URL if cleaned.is_empty() or cleaned in RETIRED_URLS else cleaned
