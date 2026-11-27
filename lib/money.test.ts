import { describe, expect, it } from "vitest";
import { formatINR, rupeesToPaise } from "./money";

describe("formatINR", () => {
  it("formats whole rupees without decimals", () => {
    expect(formatINR(50000)).toBe("₹500");
  });
  it("uses Indian digit grouping", () => {
    expect(formatINR(12345600)).toBe("₹1,23,456");
  });
  it("keeps paise when present", () => {
    expect(formatINR(123450)).toBe("₹1,234.50");
  });
  it("rejects NaN", () => {
    expect(() => formatINR(Number.NaN)).toThrow();
  });
});

describe("rupeesToPaise", () => {
  it("parses formatted strings", () => {
    expect(rupeesToPaise("₹1,234.50")).toBe(123450);
  });
  it("avoids float drift", () => {
    expect(rupeesToPaise(19.99)).toBe(1999);
  });
  it("rejects negatives and junk", () => {
    expect(rupeesToPaise(-1)).toBeNull();
    expect(rupeesToPaise("abc")).toBeNull();
  });
});
