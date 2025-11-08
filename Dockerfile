# ---------- Single-file SantaGen Backend ----------
# No unzip needed; this Dockerfile writes server.js and package.json for you.

FROM node:20-alpine

# Basic OS utilities (for curl/wget)
RUN apk add --no-cache curl bash

WORKDIR /app
ENV NODE_ENV=production
ENV PORT=8080

# Create package.json on the fly and add deps
RUN npm init -y \
  && npm pkg set name="santagen-backend" \
  && npm pkg set version="1.0.0" \
  && npm pkg set type="module" \
  && npm pkg set scripts.start="node server.js" \
  && npm pkg set dependencies.express="^4.19.2" \
  && npm pkg set dependencies.cors="^2.8.5" \
  && npm pkg set dependencies.body-parser="^1.20.2" \
  && npm pkg set dependencies.nanoid="^5.0.7"

# Create public assets (poster image)
RUN mkdir -p /app/public \
  && curl -L "https://dummyimage.com/800x450/cc0000/ffffff&text=Santa+Preview" -o /app/public/santa_poster.jpg

# Write server.js with a heredoc (no external files needed)
RUN bash -lc 'cat > /app/server.js << "JS"
import express from "express";
import cors from "cors";
import bodyParser from "body-parser";
import { nanoid } from "nanoid";

const app = express();
const PORT = process.env.PORT || 8080;

// Basic middleware
app.use(cors());
app.use(bodyParser.json());

// Static public (poster & any future assets)
app.use("/public", express.static("public"));

// Health check
app.get("/health", (req, res) => {
  res.json({ ok: true, service: "santagen-backend", time: new Date().toISOString() });
});

// Helper to build a sample script
function makeScript(payload) {
  const {
    from = "Mam & Dad",
    traits = "kind, helpful, brave",
    childName = "Ava",
    age = "6",
    pets = "",
    favs = "lego, football, hot cocoa",
    messageType = "single", // "single" or "double"
  } = payload || {};

  const wishbit = messageType === "double"
    ? "Santa: Thanks for sending your wish list. I will check it twice and reply soon with a confirmation!"
    : "Santa: Wishing you a magical Christmas full of joy and surprises!";

  return `Ho ho ho! Santa here!
From: ${from}.
This year I heard that ${childName} (${age}) has been ${traits}.
I also heard about ${pets || "your lovely family"} and your favorite things like ${favs}.
${wishbit}
Merry Christmas! 🎅✨`;
}

// Mock API to queue a "video generation" job
app.post("/api/generate-video", (req, res) => {
  try {
    const { messageType = "single" } = req.body || {};
    const jobId = "job_" + nanoid(10);

    const price = messageType === "double" ? 10.75 : 6.75;

    const script = makeScript(req.body);

    // Return a mock response immediately
    res.json({
      ok: true,
      status: "queued",
      jobId,
      price,
      currency: "EUR",
      // This is a demo poster the frontend can display as a "preview"
      previewUrl: "/public/santa_poster.jpg",
      // The text Santa will read when you plug in a real generator later
      script,
      messageType,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ ok: false, error: "Internal error" });
  }
});

// Fallback
app.get("/", (req, res) => {
  res.send("SantaGen backend is running. Use POST /api/generate-video");
});

// Start server
app.listen(PORT, () => {
  console.log("SantaGen backend listening on :" + PORT);
});
JS'

EXPOSE 8080
CMD ["npm", "start"]
