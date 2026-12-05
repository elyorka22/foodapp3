'use client';

import { CustomerOtpForm } from '@/components/auth/customer-otp-form';
import type { CustomerAuthResponse } from '@/lib/customer-auth';
import { uz } from '@/lib/uz';

type Props = {
  onSuccess: (res: CustomerAuthResponse) => void;
  onPending?: (res: CustomerAuthResponse | null) => void;
  onStepChange?: (step: 'phone' | 'code' | 'name') => void;
  onSwitchToLogin?: () => void;
};

export function CustomerRegisterForm({ onSuccess, onPending, onStepChange, onSwitchToLogin }: Props) {
  return (
    <section aria-label={uz.register}>
      <CustomerOtpForm
        askNameAfter
        onSuccess={onSuccess}
        onPending={onPending}
        onStepChange={onStepChange}
        phoneFooter={
          onSwitchToLogin ? (
            <div className="space-y-2">
              <p className="text-center text-[13px] font-medium text-zinc-500">
                {uz.alreadyHaveAccount}
              </p>
              <button
                type="button"
                className="flex h-[52px] w-full items-center justify-center rounded-2xl border border-zinc-200 bg-white text-[15px] font-bold text-zinc-900 active:bg-zinc-50"
                onClick={onSwitchToLogin}
              >
                {uz.signIn}
              </button>
            </div>
          ) : null
        }
      />
    </section>
  );
}
