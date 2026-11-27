import Link from "next/link";
import { APP_NAME } from "@/lib/config";
import { cn } from "@/lib/utils";

/** Plate mark: a ring (the plate) with a leaf-shaped accent — original artwork. */
export function LogoMark({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 32 32" className={cn("size-8", className)} aria-hidden>
      <circle cx="16" cy="16" r="15" className="fill-primary" />
      <circle cx="16" cy="16" r="9.5" fill="none" strokeWidth="2.2" className="stroke-primary-foreground/90" />
      <path d="M16 9.5c3.8 1.6 5 5.4 3.2 9.4-3.8-1-5.6-4.6-3.2-9.4Z" className="fill-accent" />
    </svg>
  );
}

export function Logo({ className }: { className?: string }) {
  return (
    <Link href="/" className={cn("inline-flex items-center gap-2 font-bold tracking-tight", className)}>
      <LogoMark />
      <span className="text-lg">{APP_NAME}</span>
    </Link>
  );
}
