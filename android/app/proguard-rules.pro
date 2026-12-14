# Release shrinking (R8) rules. The Flutter Gradle plugin adds this file to
# the release build automatically.

# WorkManager (pulled in by Google Mobile Ads) stores its jobs in a Room
# database. Room creates the generated *_Impl class by reflection, so R8 must
# keep its constructor; without this the app crashes at launch with
# "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(...); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }

# WorkManager also creates workers and input mergers by class name.
-keep class * extends androidx.work.ListenableWorker {
    <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.work.InputMerger { <init>(); }
