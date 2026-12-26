import { SUPPORT_ADDRESS } from '@/lib/env'

export default function AboutPage() {
  return (
    <>
      <h1 className="text-xl font-medium">About</h1>
      <p>Write to {SUPPORT_ADDRESS}.</p>
    </>
  )
}
