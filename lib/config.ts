/**
 * App-wide constants. The product name lives ONLY here (it is a placeholder).
 */
export const APP_NAME = "ZeroPlate";
export const APP_TAGLINE = "Good food, rescued. Profit for vendors, meals for everyone.";

export const CITY = {
  name: "Bengaluru",
  center: { lat: 12.9575, lng: 77.6297 },
  neighbourhoods: [
    { slug: "indiranagar", name: "Indiranagar", lat: 12.9719, lng: 77.6412 },
    { slug: "koramangala", name: "Koramangala", lat: 12.9352, lng: 77.6245 },
    { slug: "hsr-layout", name: "HSR Layout", lat: 12.9116, lng: 77.6474 },
  ],
} as const;

export const HOLD_MINUTES = 10;
export const MAX_QTY_PER_RESERVATION = 5;
