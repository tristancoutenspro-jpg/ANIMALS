# 🐾 Vanimals

**Vanimals** is a web platform that connects pet owners with veterinarians, from booking appointments to tracking health, with **Paw**, an AI assistant that knows each pet and can book visits for its owner.

🌐 **Live demo: [vanimals.eu](https://www.vanimals.eu)**

Built by a team of three in two weeks during the AI Software Development Bootcamp at [Le Wagon](https://www.lewagon.com/).

<!-- Add a screenshot or GIF here, e.g. ![Vanimals](docs/screenshot.png) -->

---

## 🔑 Try it

Sign in on [vanimals.eu](https://www.vanimals.eu) with one of these demo accounts (password: `password`):

| Role | Email | What to try |
|---|---|---|
| Pet owner | `john@animals.test` | Ask Paw to book a visit for Scott, browse the clinics map, check the calendar |
| Veterinarian (clinic admin) | `samuel@animals.test` | Approve requests, write medical records, propose follow-ups, manage the team |

---

## ✨ Features

### For pet owners
- 🤖 **Paw, the AI assistant**: a chat that knows the pet's profile and medical history. Through tool calling, it finds free slots and books appointments, always asking the owner to confirm first
- 🐶 **Pet profiles**: species, breed, age, weight, neutered status, photo, medical notes
- 🗺️ **Clinics map** (Mapbox): nearby clinics with ratings, opening hours and their vets
- 📅 **Appointment booking** based on vets' actual availability, with a family vet for each pet
- 💊 **Health records**: treatments, dosages, start and end dates, visit reports
- 🗓️ **Calendar** of visits and ongoing treatments, with `.ics` export

### For vets and clinics
- 🏥 **Clinic management**: address, geolocation, specialty, opening hours
- 👥 **Teams**: veterinarians and staff, email invitations, join requests, admin roles
- ✅ **Requests**: approve or decline bookings, propose follow-up appointments
- 🗓️ **Weekly availability** and appointment calendar
- 📢 **Announcements** sent to the clinic's clients, targeted by species and severity

---

## 🛠️ Tech stack

| Area | Technologies |
|---|---|
| Back end | Ruby on Rails 8.1, PostgreSQL |
| Front end | Hotwire (Turbo, Stimulus), Bootstrap 5, Sass, Font Awesome, Simple Form |
| Auth & authorization | Devise (separate owner and vet accounts), Pundit |
| AI | RubyLLM (OpenAI GPT-4.1) with tool calling, Markdown rendering with Kramdown and Rouge |
| Maps | Mapbox |
| Search | pg_search |
| Files & images | Active Storage, Cloudinary, image_processing / libvips |
| Jobs, cache & real time | Solid Queue, Solid Cache, Solid Cable |
| Deployment | Heroku |
| Testing & code quality | Minitest, Capybara, RuboCop, Brakeman, bundler-audit |

---

## 🚀 Running locally

### Requirements
- Ruby (version in `.ruby-version`)
- PostgreSQL
- libvips (`brew install vips` on macOS)

### Setup

```bash
git clone https://github.com/tristancoutenspro-jpg/ANIMALS.git
cd ANIMALS
bundle install
```

Create a `.env` file at the project root:

```env
OPENAI_API_KEY=your_openai_key
MAPBOX_API_KEY=your_mapbox_key
CLOUDINARY_URL=cloudinary://...   # required in production
```

Set up the database with demo data and start the server:

```bash
bin/rails db:setup   # SKIP_PHOTOS=1 bin/rails db:setup for a faster, offline seed
bin/dev
```

The app runs at http://localhost:3000. The demo accounts above work locally too.

Run the tests:

```bash
bin/rails test
```

---

## 📂 Data model (overview)

- `User`: pet owner
- `Vet`: clinic professional (veterinarian or staff), with its own login
- `Pet`: linked to its owner and its family vet
- `Clinic`, `ClinicMembership`, `ClinicInvitation`: clinics and teams
- `Availability`, `Appointment`: time slots and appointments (including follow-ups)
- `PetFile`: treatments and visit reports
- `Chat`, `Message`: conversations with Paw
- `Announcement`: clinic announcements

---

## 👥 Team

Vanimals was designed and built together by:

- **Tristan Coutens**: original idea and lead developer · [LinkedIn](https://www.linkedin.com/in/tristan-coutens-64042428b)
- **Tebatsi Mubita**
- **Orlando Urbinati**
