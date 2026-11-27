import * as React from "react";
import { cva, type VariantProps } from "class-variance-authority";
import { cn } from "@/lib/utils";

const badgeVariants = cva(
  "inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-semibold [&_svg]:size-3",
  {
    variants: {
      variant: {
        green: "bg-primary-soft text-primary",
        saffron: "bg-accent-soft text-warning dark:text-accent",
        muted: "bg-muted text-muted-foreground",
        danger: "bg-danger/10 text-danger",
        outline: "border text-foreground",
      },
    },
    defaultVariants: { variant: "green" },
  },
);

export interface BadgeProps
  extends React.HTMLAttributes<HTMLSpanElement>,
    VariantProps<typeof badgeVariants> {}

export function Badge({ className, variant, ...props }: BadgeProps) {
  return <span className={cn(badgeVariants({ variant }), className)} {...props} />;
}
