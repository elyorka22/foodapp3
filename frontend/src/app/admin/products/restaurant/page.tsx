import { redirect } from 'next/navigation';

export default function AdminRestaurantProductsRedirect() {
  redirect('/admin/dish-categories');
}
