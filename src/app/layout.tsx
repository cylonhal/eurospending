import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Eurospending — EU economic data",
  description:
    "Tracking spending, debt, and economic indicators across the European Union and the euro currency.",
  metadataBase: new URL(process.env.NEXT_PUBLIC_SITE_URL ?? "https://eurospending.com"),
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body className="min-h-screen antialiased">{children}</body>
    </html>
  );
}
