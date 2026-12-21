# BloodConnect ZM

BloodConnect ZM is a Flutter app for voluntary blood donors, people seeking donations, registered healthcare facilities, and administrators. It uses one app with role-specific dashboards. Requests stay private and pending until assigned facility staff verify them, or an administrator verifies them with the facility.

## Current project state

- Role-based mobile app shell for donors, requesters, and administrators.
- Android and iOS platform scaffolding for the mobile app.
- Donor profile, blood request, donor search, notifications, donation history, and profile screens.
- Firebase Auth and Firestore integration points, with a preview mode that runs before Firebase is configured.
- Firestore rules that keep pending requests private and reserve approval actions for administrator custom claims.
- A searchable Zambia Health Facility Registry snapshot for hospitals, clinics, and health centres. Users can filter by province and district or opt in to one-time location sorting; the location is not saved.
- A facility staff role that admins assign to an existing account and a specific registered facility.

## Run the app

Install Flutter, then run:

```sh
flutter pub get
flutter run
```

The app can be previewed without Firebase. Sign-in and data persistence require Firebase configuration.

## Configure Firebase

1. Create a Firebase project and add Android and iOS apps using the package/bundle identifiers generated for this project.
2. From the project directory, run `flutterfire configure` for Android and iOS.
3. Keep the generated `android/app/google-services.json` and `lib/firebase_options.dart` files, then enable Email/Password Authentication and Cloud Firestore.
4. Deploy `firestore.rules` and `firestore.indexes.json` with the Firebase CLI.
5. Facility-verified requests create in-app alerts for opted-in matching donors through Firestore. Phone push alerts are not part of the current Spark workflow; the Firebase Cloud Messaging function in `functions/` remains undeployed.
6. Location is optional. The app asks for foreground location access only when someone taps “Use my location” in the facility picker. It uses the position on the device to sort the registry and does not save it with the request. No Maps API key is needed.
7. Grant administrator access by setting the `admin: true` Firebase Authentication custom claim from a trusted server environment. Never let a client set this claim.
8. Administrators can assign facility access in the app after a staff member creates an account and the administrator verifies their employment with the facility. Assigned staff should sign out and back in to refresh their role.

## Request review and privacy

New requests include a facility selected from the official directory and are written with `pending` status. They are visible only to their requester, assigned facility staff, and administrators. Facility staff can verify requests assigned to their facility; administrators can verify requests as a fallback. Verified requests are shown to opted-in donors in the same province, with requests in the donor's district sorted first. Sensitive requester contact details are stored separately in `request_private`; they are never included in donor search results. Do not store patient names, national IDs, or medical records in public request documents.

Matching is a connection aid only. It does not establish blood compatibility, donor eligibility, or clinical urgency. Donors and requesters coordinate through the selected hospital/clinic or its authorized blood service. The facility and blood service manage donation, infection screening, recipient compatibility testing, and the clinical decision to transfuse. The app must never suggest direct donor-to-recipient blood handover or present request verification as approval of a blood unit or transfusion.

## Roles

- **Donor:** manage donor details, set alert consent and availability, find approved opportunities, and record donations.
- **Requester:** create and track requests. Individuals may submit requests, but each request must be verified against a healthcare facility before donors can see it.
- **Facility staff:** review and verify requests assigned to their registered facility. Access is assigned by an administrator and cannot be selected during public sign-up.
- **Administrator:** oversee donors, assign facility staff, and review requests when facility staff are not using the app. Production admin access is controlled by Firebase custom claims.

## Facility directory

The app bundles a snapshot downloaded from the [Zambia Health Facility Registry](https://zhfr.moh.gov.zm/) on 21 December 2026. It includes published, operational hospitals, clinics, and health centres. Replace `assets/zambia_facilities.csv` with a fresh registry export when the directory is updated. The directory offers a CSV download and a public FHIR API for future synchronization.

## Next implementation steps

1. Deploy the updated Firestore rules and indexes to enable facility access and nearby request ordering.
2. Test real requester, donor, facility staff, and administrator accounts with the Firebase project.
3. Add production QA, accessibility review, and a scheduled facility directory refresh.
