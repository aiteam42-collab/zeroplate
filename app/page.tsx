import Link from "next/link";
import {
  BrainCircuit,
  Camera,
  HandHeart,
  IndianRupee,
  Leaf,
  MapPin,
  ShieldCheck,
  Store,
  UtensilsCrossed,
} from "lucide-react";
import { SiteHeader } from "@/components/site-header";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { buttonVariants } from "@/components/ui/button";
import { APP_NAME, CITY } from "@/lib/config";
import { formatINR } from "@/lib/money";

const roles = [
  {
    icon: Store,
    title: "Vendors",
    body: "Know tonight's surplus before it happens, list it from one photo, and earn a profit on every rescued item.",
  },
  {
    icon: UtensilsCrossed,
    title: "Customers",
    body: "Find fresh food from neighbourhood bakeries and restaurants at a big discount. Reserve, pay, and pick up.",
  },
  {
    icon: HandHeart,
    title: "Charities",
    body: "Verified NGOs claim food that can't be sold at a profit, for free, with a signed donation record.",
  },
];

const steps = [
  {
    icon: BrainCircuit,
    title: "Predict",
    body: "A forecast trained on each shop's own history, weather and holidays says what will be left over, and how much less to bake tomorrow.",
  },
  {
    icon: Camera,
    title: "List in seconds",
    body: "Snap the tray or say “12 croissant aur 5 veg puff bache hain”. The draft is ready to check and publish.",
  },
  {
    icon: IndianRupee,
    title: "Price for profit",
    body: "The price drops through the pickup window but never below a floor that covers cost, packaging, commission and margin.",
  },
];

/** A worked example of the profit floor shown on the landing page (same formula as the engine). */
const example = { cost: 2200, packaging: 500, commission: 0.1, margin: 0.15, mrp: 8000 };
const floor =
  Math.ceil((example.cost * (1 + example.margin) + example.packaging) / (1 - example.commission) / 500) * 500;

export default function Home() {
  return (
    <>
      <SiteHeader />
      <main>
        {/* Hero */}
        <section className="relative">
          <div
            aria-hidden
            className="pointer-events-none absolute inset-0 overflow-hidden [mask-image:linear-gradient(to_bottom,black_60%,transparent)]"
          >
            <div className="absolute -top-32 right-[-10%] size-[28rem] rounded-full bg-accent/20 blur-3xl" />
            <div className="absolute -top-24 left-[-25%] size-[26rem] rounded-full bg-primary/12 blur-3xl" />
          </div>
          <div className="relative mx-auto max-w-6xl px-4 pb-16 pt-12 md:pb-24 md:pt-20">
            <Badge variant="saffron" className="mb-5">
              <MapPin aria-hidden /> Live in {CITY.neighbourhoods.map((n) => n.name).join(" · ")}
            </Badge>
            <h1 className="max-w-3xl text-4xl font-extrabold leading-[1.05] tracking-tight md:text-6xl">
              Tonight&apos;s extra food, <span className="text-primary">rescued</span>, not{" "}
              <span className="text-accent">binned</span>.
            </h1>
            <p className="mt-5 max-w-xl text-lg text-muted-foreground">
              {APP_NAME} helps {CITY.name}&apos;s bakeries and restaurants sell surplus food to nearby people
              at a discount, always at a profit, and gives the rest to charities for free.
            </p>
            <div className="mt-8 flex flex-wrap gap-3">
              <Link href="#how" className={buttonVariants({ size: "lg" })}>
                See how it works
              </Link>
              <Link href="#pricing" className={buttonVariants({ size: "lg", variant: "outline" })}>
                Why vendors never lose money
              </Link>
            </div>
          </div>
        </section>

        {/* Roles */}
        <section className="mx-auto max-w-6xl px-4 pb-16" aria-labelledby="roles-heading">
          <h2 id="roles-heading" className="sr-only">
            Who it&apos;s for
          </h2>
          <div className="grid gap-4 md:grid-cols-3">
            {roles.map(({ icon: Icon, title, body }) => (
              <Card key={title}>
                <CardHeader>
                  <span className="mb-2 grid size-11 place-items-center rounded-full bg-primary-soft text-primary">
                    <Icon className="size-5" aria-hidden />
                  </span>
                  <CardTitle>{title}</CardTitle>
                </CardHeader>
                <CardContent>
                  <CardDescription className="text-[15px] leading-relaxed">{body}</CardDescription>
                </CardContent>
              </Card>
            ))}
          </div>
        </section>

        {/* How it works */}
        <section id="how" className="scroll-mt-20 border-y bg-muted/50">
          <div className="mx-auto max-w-6xl px-4 py-16">
            <h2 className="text-2xl font-bold tracking-tight md:text-3xl">How it works</h2>
            <ol className="mt-8 grid gap-6 md:grid-cols-3">
              {steps.map(({ icon: Icon, title, body }, i) => (
                <li key={title} className="flex gap-4">
                  <span className="grid size-10 shrink-0 place-items-center rounded-full bg-accent text-accent-foreground font-bold">
                    {i + 1}
                  </span>
                  <div>
                    <h3 className="flex items-center gap-2 font-semibold">
                      <Icon className="size-4 text-primary" aria-hidden /> {title}
                    </h3>
                    <p className="mt-1.5 text-sm leading-relaxed text-muted-foreground">{body}</p>
                  </div>
                </li>
              ))}
            </ol>
          </div>
        </section>

        {/* Pricing explainer */}
        <section id="pricing" className="mx-auto max-w-6xl scroll-mt-20 px-4 py-16">
          <div className="grid items-center gap-8 md:grid-cols-2">
            <div>
              <h2 className="text-2xl font-bold tracking-tight md:text-3xl">
                A price floor that protects every vendor
              </h2>
              <p className="mt-3 text-muted-foreground">
                Every listing has a minimum price that covers the cost of making it, packaging, the platform
                commission and the shop&apos;s own minimum margin. Customers never see the floor. If an item
                can&apos;t be sold above it, it goes to a charity instead.
              </p>
              <p className="mt-4 flex items-center gap-2 text-sm font-medium text-primary">
                <ShieldCheck className="size-4" aria-hidden /> Enforced by the app and again by the database.
              </p>
            </div>
            <Card>
              <CardHeader>
                <CardTitle>Example: one croissant</CardTitle>
                <CardDescription>Menu price {formatINR(example.mrp)}</CardDescription>
              </CardHeader>
              <CardContent>
                <dl className="tabular space-y-2 text-sm">
                  <Row label="Cost to make" value={formatINR(example.cost)} />
                  <Row label="+ Minimum margin (15%)" value={formatINR(example.cost * example.margin)} />
                  <Row label="+ Packaging" value={formatINR(example.packaging)} />
                  <Row
                    label="After 10% commission"
                    value={formatINR(
                      Math.round(
                        (example.cost * (1 + example.margin) + example.packaging) / (1 - example.commission),
                      ),
                    )}
                  />
                  <div className="my-2 border-t" />
                  <Row label="Lowest price, rounded up to ₹5" value={formatINR(floor)} strong />
                </dl>
              </CardContent>
            </Card>
          </div>
        </section>
      </main>

      <footer className="border-t">
        <div className="mx-auto flex max-w-6xl flex-col gap-2 px-4 py-8 text-sm text-muted-foreground md:flex-row md:items-center md:justify-between">
          <p className="flex items-center gap-2">
            <Leaf className="size-4 text-primary" aria-hidden /> {APP_NAME} · built for a hackathon in{" "}
            {CITY.name}
          </p>
          <Link href="/design" className="hover:text-foreground">
            Design system
          </Link>
        </div>
      </footer>
    </>
  );
}

function Row({ label, value, strong }: { label: string; value: string; strong?: boolean }) {
  return (
    <div
      className={strong ? "flex justify-between text-base font-bold text-primary" : "flex justify-between"}
    >
      <dt className={strong ? undefined : "text-muted-foreground"}>{label}</dt>
      <dd>{value}</dd>
    </div>
  );
}
