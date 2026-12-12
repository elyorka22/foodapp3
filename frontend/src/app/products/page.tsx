import { redirect } from 'next/navigation';

/** Old grocery link. The home page is the store list now. */
export default function ProductsPage() {
  redirect('/');
}
