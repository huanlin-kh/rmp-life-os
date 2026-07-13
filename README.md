# RMP

RMP is a Human Action Operating System.

This repository is governed by the RMP Module Development Standard (MDS).

## Module Development Standard

Before any module development, read:

- `docs/RMP-Module-Development-Standard.md`

MDS is above Prompt.

MDS is above Engine.

MDS is above AI.

Any new module must follow:

```text
Knowledge Library
↓
Contract
↓
Engine Implementation
↓
Unit Test
↓
Integration Test
↓
Architecture Review
↓
Freeze
```

Do not skip steps.

Do not develop Engine directly.

Do not bypass tests.

## Getting Started

This is a [Next.js](https://nextjs.org) project.

First, run the development server:

```bash
npm run dev
# or
yarn dev
# or
pnpm dev
# or
bun dev
```

Open [http://localhost:3000](http://localhost:3000) with your browser to see the result.

Before editing code for a module, follow MDS first.

This project uses [`next/font`](https://nextjs.org/docs/app/building-your-application/optimizing/fonts) to automatically optimize and load [Geist](https://vercel.com/font), a new font family for Vercel.

## Learn More

To learn more about Next.js, take a look at the following resources:

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API.
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial.

You can check out [the Next.js GitHub repository](https://github.com/vercel/next.js) - your feedback and contributions are welcome!

## Deploy on Vercel

The easiest way to deploy your Next.js app is to use the [Vercel Platform](https://vercel.com/new?utm_medium=default-template&filter=next.js&utm_source=create-next-app&utm_campaign=create-next-app-readme) from the creators of Next.js.

Check out our [Next.js deployment documentation](https://nextjs.org/docs/app/building-your-application/deploying) for more details.
