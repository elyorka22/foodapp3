import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { HelpRequestStatus } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { normalizePhone } from '../../common/utils/phone.util';
import { CreateHelpRequestDto } from './dto/create-help-request.dto';

@Injectable()
export class HelpRequestsService {
  constructor(private prisma: PrismaService) {}

  async create(dto: CreateHelpRequestDto) {
    const phone = normalizePhone(dto.phone);
    if (!/^\+998\d{9}$/.test(phone)) {
      throw new BadRequestException('Telefon raqam noto‘g‘ri');
    }
    const saved = await this.prisma.helpRequest.create({
      data: { phone },
    });
    return { id: saved.id, ok: true };
  }

  async list() {
    const rows = await this.prisma.helpRequest.findMany({
      orderBy: [{ status: 'desc' }, { createdAt: 'desc' }],
      take: 200,
    });
    return {
      items: rows.map((row) => ({
        id: row.id,
        phone: row.phone,
        status: row.status,
        createdAt: row.createdAt,
        handledAt: row.handledAt,
      })),
    };
  }

  async markDone(id: string) {
    const existing = await this.prisma.helpRequest.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('So‘rov topilmadi');
    const saved = await this.prisma.helpRequest.update({
      where: { id },
      data: {
        status: HelpRequestStatus.DONE,
        handledAt: existing.handledAt ?? new Date(),
      },
    });
    return {
      id: saved.id,
      phone: saved.phone,
      status: saved.status,
      createdAt: saved.createdAt,
      handledAt: saved.handledAt,
    };
  }
}
