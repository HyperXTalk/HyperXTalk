/* Copyright (C) 2027 HyperXTalk contributors.

This file is part of HyperXTalk.

HyperXTalk is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

HyperXTalk is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
details.

You should have received a copy of the GNU General Public License
along with HyperXTalk.  If not see <http://www.gnu.org/licenses/>. */

// Included ahead of libFoundation's ICU files by tools/ci/g++-icu58, for its
// tests only. The engine's build does not use this file.
//
// Up to ICU 60, ICU's headers ended with "using namespace icu", and any of
// them declared ICU's main classes. libFoundation counts on both. Newer ones
// do neither.

#ifndef __MC_ICU_COMPAT__
#define __MC_ICU_COMPAT__

#include <unicode/locid.h>
#include <unicode/unistr.h>

U_NAMESPACE_USE

#endif
