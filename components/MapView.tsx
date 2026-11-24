"use client";

import dynamic from "next/dynamic";
import type { Hotel } from "@/lib/types";

const Map = dynamic(() => import("./Map"), {
  ssr: false,
  loading: () => (
    <div className="h-[520px] animate-pulse rounded-3xl bg-surface" />
  ),
});

export default function MapView({
  hotels,
  height = 520,
}: {
  hotels: Hotel[];
  height?: number;
}) {
  return <Map hotels={hotels} height={height} />;
}