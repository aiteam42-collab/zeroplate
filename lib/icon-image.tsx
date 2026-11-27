import { ImageResponse } from "next/og";

/** Renders the plate mark as a PNG (used for favicon, apple icon and PWA icons). */
export function renderIcon(size: number) {
  const ring = Math.round(size * 0.6);
  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          background: "#1f6b47",
        }}
      >
        <div
          style={{
            width: ring,
            height: ring,
            borderRadius: "50%",
            border: `${Math.max(2, Math.round(size * 0.07))}px solid #ffffff`,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <div
            style={{
              width: Math.round(size * 0.18),
              height: Math.round(size * 0.28),
              background: "#f08a1c",
              borderRadius: "50% 50% 50% 50% / 60% 60% 40% 40%",
              transform: "rotate(20deg)",
            }}
          />
        </div>
      </div>
    ),
    { width: size, height: size },
  );
}
