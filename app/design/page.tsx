import type { Metadata } from "next";
import { SiteHeader } from "@/components/site-header";
import { BottomNav } from "@/components/bottom-nav";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input, Label } from "@/components/ui/input";
import { Skeleton } from "@/components/ui/skeleton";
import { formatINR } from "@/lib/money";
import { DesignDemos } from "./demos";

export const metadata: Metadata = { title: "Design system" };

const swatches = [
  ["primary", "Deep green — trust, primary actions"],
  ["accent", "Saffron — appetite, highlights"],
  ["primary-soft", "Soft green — chips, icon wells"],
  ["accent-soft", "Soft saffron — warnings, deals"],
  ["muted", "Muted — sections, skeletons"],
  ["danger", "Danger — destructive actions"],
] as const;

export default function DesignPage() {
  return (
    <>
      <SiteHeader />
      <main className="mx-auto max-w-4xl space-y-10 px-4 pb-28 pt-8">
        <header>
          <h1 className="text-3xl font-bold tracking-tight">Design system</h1>
          <p className="mt-2 text-muted-foreground">
            The building blocks every screen uses. Try the dark-mode toggle in the header.
          </p>
        </header>

        <Section title="Colour">
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
            {swatches.map(([name, desc]) => (
              <div key={name} className="overflow-hidden rounded-md border">
                <div className="h-16" style={{ background: `var(--${name})` }} />
                <div className="p-3">
                  <p className="text-sm font-semibold">{name}</p>
                  <p className="text-xs text-muted-foreground">{desc}</p>
                </div>
              </div>
            ))}
          </div>
        </Section>

        <Section title="Type">
          <div className="space-y-2">
            <p className="text-4xl font-extrabold tracking-tight">Display 36</p>
            <p className="text-2xl font-bold">Heading 24</p>
            <p className="text-base">Body 16 — Inter, with tabular numbers for prices.</p>
            <p className="tabular text-2xl font-bold text-primary">{formatINR(4500)}</p>
            <p className="text-sm text-muted-foreground">Caption 14</p>
          </div>
        </Section>

        <Section title="Buttons, toasts and celebrations">
          <DesignDemos />
        </Section>

        <Section title="Badges">
          <div className="flex flex-wrap gap-2">
            <Badge>Veg</Badge>
            <Badge variant="saffron">Only 2 left</Badge>
            <Badge variant="muted">Pickup 8–9 pm</Badge>
            <Badge variant="danger">Expired</Badge>
            <Badge variant="outline">Bakery</Badge>
          </div>
        </Section>

        <Section title="Form fields">
          <div className="grid max-w-sm gap-4">
            <div className="grid gap-1.5">
              <Label htmlFor="demo-name">Shop name</Label>
              <Input id="demo-name" placeholder="e.g. Koramangala Bakehouse" />
            </div>
            <div className="grid gap-1.5">
              <Label htmlFor="demo-err">FSSAI licence number</Label>
              <Input id="demo-err" defaultValue="123" aria-invalid aria-describedby="demo-err-msg" />
              <p id="demo-err-msg" className="text-sm text-danger">
                FSSAI licence numbers have 14 digits.
              </p>
            </div>
          </div>
        </Section>

        <Section title="Cards and loading skeletons">
          <div className="grid gap-4 sm:grid-cols-2">
            <Card>
              <CardHeader>
                <CardTitle>Butter croissant × 6</CardTitle>
                <CardDescription>Koramangala Bakehouse · 0.8 km</CardDescription>
              </CardHeader>
              <CardContent className="flex items-end justify-between">
                <div>
                  <p className="tabular text-2xl font-bold text-primary">{formatINR(4500)}</p>
                  <p className="tabular text-sm text-muted-foreground line-through">{formatINR(8000)}</p>
                </div>
                <Badge variant="saffron">44% off</Badge>
              </CardContent>
            </Card>
            <Card aria-label="Loading">
              <CardHeader>
                <Skeleton className="h-5 w-2/3" />
                <Skeleton className="h-4 w-1/2" />
              </CardHeader>
              <CardContent className="space-y-2">
                <Skeleton className="h-7 w-24" />
                <Skeleton className="h-4 w-16" />
              </CardContent>
            </Card>
          </div>
        </Section>

        <p className="text-sm text-muted-foreground md:hidden">
          The tab bar at the bottom is the mobile app shell each role will use.
        </p>
      </main>
      <BottomNav
        items={[
          { href: "/", label: "Home", icon: "home" },
          { href: "/design", label: "Design", icon: "palette" },
        ]}
      />
    </>
  );
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="space-y-4">
      <h2 className="text-lg font-semibold">{title}</h2>
      {children}
    </section>
  );
}
