/** Copy of an order payload without the customer's phone. Courier and address stay. */
export function hideCustomerPhone(payload: unknown): unknown {
  if (!payload || typeof payload !== 'object') return payload;

  const order = { ...(payload as Record<string, unknown>) };
  const guest = order.guestOrder;
  if (!guest || typeof guest !== 'object') return order;

  const guestCopy = { ...(guest as Record<string, unknown>) };
  delete guestCopy.phone;

  const customer = guestCopy.customer;
  if (customer && typeof customer === 'object') {
    const customerCopy = { ...(customer as Record<string, unknown>) };
    delete customerCopy.phone;
    guestCopy.customer = customerCopy;
  }

  order.guestOrder = guestCopy;
  return order;
}
