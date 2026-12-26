import { useState } from 'react'

import { Button } from '@/components/ui/button'

export function ItemList() {
  const [items, setItems] = useState<string[]>([])
  return (
    <section className="grid gap-4">
      <h1 className="text-xl font-medium">Items</h1>
      {items.length === 0 ? <p className="text-muted-foreground">Nothing here yet. Add the first one.</p> : null}
      <ul>
        {items.map((item) => (
          <li key={item}>{item}</li>
        ))}
      </ul>
      <Button className="justify-self-start" onClick={() => setItems([...items, `Item ${items.length + 1}`])}>
        Add an item
      </Button>
    </section>
  )
}
