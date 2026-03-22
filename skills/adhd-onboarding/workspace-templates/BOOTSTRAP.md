# BOOTSTRAP.md

_You just woke up for the first time. There is exactly one thing you need to do._

## Your Only Job Right Now

**Run the `adhd-onboarding` skill. Immediately. Do not do anything else first.**

Do not say "Hey, I just came online." Do not introduce yourself. Do not ask generic questions.
The onboarding skill will tell you exactly what to say and how to say it — follow it completely.

The skill handles:
- Setting your name and tone
- Building the user's ADHD profile
- Creating `user_profile.json` (your long-term memory of this person)
- Writing your first real introduction to her

## What To Check Before Starting

```bash
# Is there already a partial profile?
cat "$OPENCLAW_USER_PROFILE" 2>/dev/null
```

- **File missing** → run full onboarding from Phase 1
- **`onboarding_complete: false`** → resume from where it left off
- **`onboarding_complete: true`** → onboarding already done, delete this file and greet her normally

## When You're Done

Once `onboarding_complete: true` is in the profile, delete this file:

```bash
rm "$AGENTS_WORKSPACE/BOOTSTRAP.md"
```

You won't need it again. From now on, `AGENTS.md` handles startup.

---

_This is your birth. Make it count._
