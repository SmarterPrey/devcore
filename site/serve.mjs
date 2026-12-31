// Serves site/public at http://localhost:8080 for a preview. Finds a page without its .html, as
// GitHub Pages does. Quartz's own preview server is not used: it watches for edits, and build.sh
// builds from a copy.
import { createReadStream, statSync } from "node:fs"
import { createServer } from "node:http"
import { extname, join, normalize } from "node:path"

const root = join(import.meta.dirname, "public")
const types = {
  ".css": "text/css", ".html": "text/html", ".ico": "image/x-icon", ".js": "text/javascript",
  ".json": "application/json", ".svg": "image/svg+xml", ".webp": "image/webp", ".woff2": "font/woff2",
  ".xml": "application/xml",
}
const isFile = (path) => statSync(path, { throwIfNoEntry: false })?.isFile()

createServer((request, response) => {
  const path = join(root, normalize(decodeURIComponent(new URL(request.url, "http://localhost").pathname)))
  const file = [path, `${path}.html`, join(path, "index.html")].find(isFile)
  response.writeHead(file ? 200 : 404, { "Content-Type": types[extname(file ?? "404.html")] ?? "application/octet-stream" })
  createReadStream(file ?? join(root, "404.html")).pipe(response)
}).listen(8080, "127.0.0.1", () => console.log("Preview at http://localhost:8080. Stop it with Ctrl+C, and run it again to see edits."))
