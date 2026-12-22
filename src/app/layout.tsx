import './globals.css';
import type { Metadata } from 'next';
export const metadata: Metadata = { title: 'Afterglow — Social, chat & watch together', description: 'A place to connect, share and watch together.' };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en" className="dark"><body>{children}</body></html>; }
