'use client';

import { useEffect, useState } from 'react';
import { CustomerOtpForm } from '@/components/auth/customer-otp-form';
import { AuthBottomSheet } from '@/components/auth/auth-bottom-sheet';
import type { CustomerAuthResponse } from '@/lib/customer-auth';
import { uz } from '@/lib/uz';

export type AuthSheetMode = 'login' | 'register';
type AuthStep = 'choice' | 'phone' | 'code' | 'name';

type Props = {
  open: boolean;
  mode: AuthSheetMode;
  onClose: () => void;
  onSwitchMode: (mode: AuthSheetMode) => void;
  onSuccess: (res: CustomerAuthResponse) => void;
};

export function CustomerAuthSheet({ open, onClose, onSuccess }: Props) {
  const [step, setStep] = useState<AuthStep>('choice');
  const [pending, setPending] = useState<CustomerAuthResponse | null>(null);

  useEffect(() => {
    if (open) return;
    setStep('choice');
    setPending(null);
  }, [open]);

  const title =
    step === 'code'
      ? uz.registerStepOtp
      : step === 'name'
        ? uz.registerStepName
        : uz.signIn;

  const close = () => {
    if (pending) {
      setPending(null);
      onSuccess(pending);
      return;
    }
    setStep('choice');
    onClose();
  };

  return (
    <AuthBottomSheet open={open} onClose={close} title={title}>
      {step === 'choice' ? (
        <div className="space-y-3">
          <button
            type="button"
            className="flex h-[52px] w-full items-center justify-center rounded-2xl bg-zinc-900 text-[15px] font-bold text-white active:opacity-90"
            onClick={() => setStep('phone')}
          >
            {uz.createNewAccount}
          </button>
          <button
            type="button"
            className="flex h-[52px] w-full items-center justify-center rounded-2xl border border-zinc-200 bg-white text-[15px] font-bold text-zinc-900 active:bg-zinc-50"
            onClick={() => setStep('phone')}
          >
            {uz.haveAccount}
          </button>
        </div>
      ) : (
        <CustomerOtpForm
          askNameAfter
          onSuccess={onSuccess}
          onPending={setPending}
          onStepChange={(next) => setStep(next)}
        />
      )}
    </AuthBottomSheet>
  );
}
