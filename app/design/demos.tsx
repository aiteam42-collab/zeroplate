"use client";

import { useState } from "react";
import confetti from "canvas-confetti";
import { toast } from "sonner";
import { PartyPopper } from "lucide-react";
import { Button } from "@/components/ui/button";

export function DesignDemos() {
  const [loading, setLoading] = useState(false);

  function simulateSave() {
    setLoading(true);
    setTimeout(() => {
      setLoading(false);
      toast.success("Saved", { description: "This is how every successful action confirms itself." });
    }, 1200);
  }

  return (
    <div className="flex flex-wrap gap-3">
      <Button onClick={simulateSave} loading={loading}>
        {loading ? "Saving…" : "Primary (try me)"}
      </Button>
      <Button variant="accent" onClick={() => confetti({ particleCount: 120, spread: 75, origin: { y: 0.7 } })}>
        <PartyPopper /> Confetti
      </Button>
      <Button variant="outline" onClick={() => toast.error("Something went wrong", { description: "Errors look like this." })}>
        Error toast
      </Button>
      <Button variant="ghost" onClick={() => toast.info("Ghost buttons are for secondary actions.")}>
        Ghost
      </Button>
      <Button
        variant="danger"
        onClick={() => toast.warning("Destructive actions always ask for confirmation first.")}
      >
        Danger
      </Button>
      <Button disabled>Disabled</Button>
    </div>
  );
}
