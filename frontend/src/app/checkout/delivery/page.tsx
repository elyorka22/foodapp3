'use client';

import { useEffect } from 'react';
import { useRouter } from 'next/navigation';

export default function CheckoutDeliveryPage() {
  const router = useRouter();

  useEffect(() => {
    router.replace('/checkout');
  }, [router]);

  return null;
}
