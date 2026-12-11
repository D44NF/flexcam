/// How to hit a pose, as the pose library explains it.
struct PoseGuide: Sendable {
    let summary: String
    let steps: [String]
    let tip: String
}

extension Strings {
    static func englishGroup(_ group: PoseGroup) -> String {
        switch group {
        case .mandatory: "Mandatory poses"
        case .quarterTurns: "Quarter turns"
        case .classic: "Classic poses"
        case .legends: "Legends"
        case .physique: "Men's Physique"
        }
    }

    static func germanGroup(_ group: PoseGroup) -> String {
        switch group {
        case .mandatory: "Pflichtposen"
        case .quarterTurns: "Vierteldrehungen"
        case .classic: "Klassische Posen"
        case .legends: "Legenden"
        case .physique: "Men's Physique"
        }
    }

    static func englishMuscle(_ muscle: Muscle) -> String {
        switch muscle {
        case .biceps: "Biceps"
        case .triceps: "Triceps"
        case .forearms: "Forearms"
        case .shoulders: "Shoulders"
        case .chest: "Chest"
        case .lats: "Lats"
        case .traps: "Traps"
        case .upperBack: "Upper back"
        case .abs: "Abs"
        case .obliques: "Obliques"
        case .serratus: "Serratus"
        case .glutes: "Glutes"
        case .quads: "Quads"
        case .hamstrings: "Hamstrings"
        case .calves: "Calves"
        }
    }

    static func germanMuscle(_ muscle: Muscle) -> String {
        switch muscle {
        case .biceps: "Bizeps"
        case .triceps: "Trizeps"
        case .forearms: "Unterarme"
        case .shoulders: "Schultern"
        case .chest: "Brust"
        case .lats: "Latissimus"
        case .traps: "Trapez"
        case .upperBack: "Oberer Rücken"
        case .abs: "Bauch"
        case .obliques: "Seitliche Bauchmuskeln"
        case .serratus: "Sägezahnmuskel"
        case .glutes: "Gesäß"
        case .quads: "Quadrizeps"
        case .hamstrings: "Beinbeuger"
        case .calves: "Waden"
        }
    }

    static func englishGuide(_ pose: BodybuildingPose) -> PoseGuide {
        switch pose {
        case .frontDoubleBiceps: PoseGuide(
            summary: "The signature front pose: arms, shoulders, chest, abs and quads all at once.",
            steps: ["Stand square to the camera, feet shoulder-width apart, one foot slightly forward.",
                    "Raise both arms out to the sides until the elbows are level with your shoulders.",
                    "Bend the elbows and bring the fists up and slightly back to peak the biceps.",
                    "Flare the lats, keep the waist tight and flex the quads."],
            tip: "Keep the elbows at shoulder height. Dropped elbows flatten the biceps.")
        case .frontLatSpread: PoseGuide(
            summary: "Shows how wide your back is from the front: the V-taper.",
            steps: ["Stand square, feet shoulder-width apart.",
                    "Place your fists or thumbs on your waist, just above the hips.",
                    "Pull the elbows forward and out, and spread the lats as wide as you can.",
                    "Lift the chest and keep the stomach tight."],
            tip: "Don't shrug. Shoulders down makes the lats look wider.")
        case .sideChest: PoseGuide(
            summary: "Shows the thickness of the chest from the side, along with arm and leg.",
            steps: ["Turn sideways with your better side to the camera.",
                    "Bend the front arm to 90 degrees and grab its wrist with the other hand.",
                    "Push the front arm into the chest to flex it, and lift the chest high.",
                    "Bend the front knee, rise on the toes and flex the calf."],
            tip: "Keep the front shoulder down so it doesn't hide the chest.")
        case .backDoubleBiceps: PoseGuide(
            summary: "The most demanding back pose: biceps, back detail, hamstrings and calves.",
            steps: ["Turn your back to the camera, one foot slightly back.",
                    "Raise the arms as in the front double biceps, elbows at shoulder height.",
                    "Flex the biceps, spread the lats, then squeeze the upper back for detail.",
                    "Rise on the back foot and flex the calf and hamstrings."],
            tip: "Lean back slightly so the light catches the detail in your back.")
        case .backLatSpread: PoseGuide(
            summary: "Back width from behind: the V-taper the judges see.",
            steps: ["Turn your back to the camera, feet together or one foot back.",
                    "Place your fists on your waist, thumbs pointing back.",
                    "Pull the elbows forward and spread the lats as wide as possible.",
                    "Flex the calves and hamstrings."],
            tip: "Spread slowly from narrow to wide, then hold the widest point.")
        case .sideTriceps: PoseGuide(
            summary: "Shows the horseshoe of the triceps from the side, with chest, leg and calf.",
            steps: ["Turn sideways with your better arm toward the camera.",
                    "Straighten the front arm down along your body, slightly back.",
                    "Reach behind your back with the other hand and grab the front wrist.",
                    "Push the front arm down to flex the triceps, bend the front knee and flex the calf."],
            tip: "Lock the elbow fully. A bent arm hides the triceps.")
        case .absAndThighs: PoseGuide(
            summary: "Abs, obliques and quads from the front.",
            steps: ["Stand square and put one leg forward.",
                    "Put both hands behind your head, elbows out.",
                    "Breathe out fully and crunch the abs down.",
                    "Flex the front thigh hard."],
            tip: "Exhale first, then crunch. Abs only show without air in the belly.")
        case .mostMuscular: PoseGuide(
            summary: "The crab most muscular: traps, chest, shoulders and arms, all flexed hard.",
            steps: ["Stand square and lean slightly forward.",
                    "Bring your fists together in front of your stomach, elbows out.",
                    "Squeeze the chest and arms and lift the traps.",
                    "Flex the legs at the same time."],
            tip: "Keep your chin up so the traps don't hide your face.")
        case .frontRelaxed: PoseGuide(
            summary: "The first quarter turn: proportions and symmetry, standing tall.",
            steps: ["Stand square with your heels close together.",
                    "Let the arms hang slightly away from the body.",
                    "Spread the lats a little and keep the stomach tight.",
                    "Flex the quads without making it look like a pose."],
            tip: "Relaxed doesn't mean loose. Everything stays tight.")
        case .sideRelaxed: PoseGuide(
            summary: "A quarter turn to the side: chest, shoulder, glutes, hamstrings and calves.",
            steps: ["Turn sideways to the camera.",
                    "Let the arms hang naturally, the near arm slightly forward.",
                    "Lift the chest and keep the stomach tight.",
                    "Flex the legs, especially the near calf."],
            tip: "Twist the upper body a touch toward the camera to show more chest.")
        case .backRelaxed: PoseGuide(
            summary: "The back quarter turn: back width, glutes, hamstrings and calves.",
            steps: ["Turn your back to the camera, heels close together.",
                    "Let the arms hang slightly away from the body.",
                    "Spread the lats a little without lifting the arms.",
                    "Flex the hamstrings and calves."],
            tip: "Keep your head straight. Looking down rounds the back.")
        case .vacuum: PoseGuide(
            summary: "The classic stomach vacuum: a tiny waist under a wide upper body.",
            steps: ["Stand square and put both hands behind your head.",
                    "Breathe out completely.",
                    "Pull your belly button in and up toward the spine, and hold it.",
                    "Spread the lats and keep the chest high."],
            tip: "Practice on an empty stomach and build up to 10 to 15 seconds.")
        case .overheadDoubleBiceps: PoseGuide(
            summary: "A double biceps with the arms higher, popular in Classic Physique for a long, flowing line.",
            steps: ["Stand square, one foot slightly forward.",
                    "Raise the elbows above shoulder height.",
                    "Bring the fists up above your head and flex the biceps.",
                    "Pull the stomach in and spread the lats."],
            tip: "Combine it with a vacuum for the classic look.")
        case .frontSingleBiceps: PoseGuide(
            summary: "One arm flexed, the other on the hip: a freestyle classic that shows a single biceps peak.",
            steps: ["Stand square or turned slightly to the side.",
                    "Raise one arm to shoulder height and flex the biceps.",
                    "Put the other hand on your hip and spread that lat.",
                    "Keep the waist tight and flex the legs."],
            tip: "Turn the flexed wrist slightly outward to peak the biceps.")
        case .handsOnHipsMostMuscular: PoseGuide(
            summary: "A most muscular with the hands on the hips: traps, shoulders and chest.",
            steps: ["Stand square and lean slightly forward.",
                    "Put your fists on your hips.",
                    "Roll the shoulders forward and lift the traps.",
                    "Squeeze the chest and flex the legs."],
            tip: "Push the hands into the hips to make everything tighter.")
        case .arnoldThreeQuarterBack: PoseGuide(
            summary: "Arnold Schwarzenegger's signature back pose: a twisted back with one biceps flexed over the shoulder.",
            steps: ["Turn your back to the camera, then twist your upper body back toward it.",
                    "Flex the near arm like a biceps pose, elbow at shoulder height.",
                    "Let the far arm hang, reaching slightly down and back.",
                    "Look over your shoulder toward the camera and flex the near calf."],
            tip: "The twist does the work. Rotate from the waist, not from the shoulders.")
        case .zanePose: PoseGuide(
            summary: "Frank Zane's signature: arms overhead and a deep vacuum, all symmetry and lines.",
            steps: ["Turn slightly to one side, one leg forward.",
                    "Raise both arms and cross the hands behind your head.",
                    "Breathe out and pull the stomach into a vacuum.",
                    "Twist the torso a little toward the camera and flex the front thigh."],
            tip: "Move slowly and hold still. This pose lives on control, not size.")
        case .victoryPose: PoseGuide(
            summary: "Sergio Oliva's victory pose: both arms raised overhead, showing a huge V-taper.",
            steps: ["Stand square, feet shoulder-width apart.",
                    "Raise both arms high above your head in a V, elbows slightly bent.",
                    "Clench the fists and flex the arms.",
                    "Spread the lats and keep the waist tight."],
            tip: "Reach as high as you can. The higher the arms, the wider the lats look.")
        case .physiqueFront: PoseGuide(
            summary: "The Men's Physique front pose: shoulders, lats and abs with a relaxed, athletic look.",
            steps: ["Stand square, one foot slightly out to the side.",
                    "Put one hand on your hip.",
                    "Let the other arm hang slightly away from the body.",
                    "Spread the lats, tighten the abs and smile."],
            tip: "Keep it effortless. No hard flexing of the arms.")
        case .physiqueBack: PoseGuide(
            summary: "The Men's Physique back pose: lat width and a narrow waist from behind.",
            steps: ["Turn your back to the camera.",
                    "Put one hand on your hip.",
                    "Let the other arm hang slightly away from the body.",
                    "Spread the lats wide and keep the shoulders down."],
            tip: "Show width, not detail. Spread, don't squeeze.")
        }
    }

    static func germanGuide(_ pose: BodybuildingPose) -> PoseGuide {
        switch pose {
        case .frontDoubleBiceps: PoseGuide(
            summary: "Die klassische Frontpose: Arme, Schultern, Brust, Bauch und Beine auf einmal.",
            steps: ["Stell dich frontal zur Kamera, Füße schulterbreit, ein Fuß leicht vor.",
                    "Heb beide Arme seitlich, bis die Ellbogen auf Schulterhöhe sind.",
                    "Beug die Ellbogen und zieh die Fäuste hoch und leicht nach hinten, damit der Bizeps spitz wird.",
                    "Lats breit machen, Taille eng halten, Beine anspannen."],
            tip: "Ellbogen auf Schulterhöhe lassen. Hängende Ellbogen machen den Bizeps flach.")
        case .frontLatSpread: PoseGuide(
            summary: "Zeigt von vorn, wie breit dein Rücken ist: das V.",
            steps: ["Stell dich frontal hin, Füße schulterbreit.",
                    "Setz die Fäuste oder Daumen an die Taille, knapp über die Hüfte.",
                    "Schieb die Ellbogen nach vorn und außen und mach die Lats so breit wie möglich.",
                    "Brust raus, Bauch fest."],
            tip: "Schultern unten lassen. Hochgezogene Schultern machen die Lats schmaler.")
        case .sideChest: PoseGuide(
            summary: "Zeigt die Dicke der Brust von der Seite, dazu Arm und Bein.",
            steps: ["Dreh dich seitlich, deine bessere Seite zur Kamera.",
                    "Beug den vorderen Arm auf 90 Grad und greif sein Handgelenk mit der anderen Hand.",
                    "Drück den vorderen Arm gegen die Brust, um sie anzuspannen, Brust hoch.",
                    "Vorderes Knie beugen, auf die Zehenspitzen und die Wade anspannen."],
            tip: "Die vordere Schulter unten lassen, sonst versteckt sie die Brust.")
        case .backDoubleBiceps: PoseGuide(
            summary: "Die anspruchsvollste Rückenpose: Bizeps, Rückendetails, Beinbeuger und Waden.",
            steps: ["Dreh der Kamera den Rücken zu, ein Fuß leicht nach hinten.",
                    "Heb die Arme wie beim Front Double Biceps, Ellbogen auf Schulterhöhe.",
                    "Bizeps anspannen, Lats breit machen, dann den oberen Rücken für die Details zusammenziehen.",
                    "Auf den hinteren Fuß hochgehen, Wade und Beinbeuger anspannen."],
            tip: "Lehn dich leicht zurück, damit das Licht die Details im Rücken zeigt.")
        case .backLatSpread: PoseGuide(
            summary: "Rückenbreite von hinten: das V aus Sicht der Kampfrichter.",
            steps: ["Dreh der Kamera den Rücken zu, Füße zusammen oder ein Fuß nach hinten.",
                    "Setz die Fäuste an die Taille, Daumen nach hinten.",
                    "Zieh die Ellbogen nach vorn und mach die Lats so breit wie möglich.",
                    "Waden und Beinbeuger anspannen."],
            tip: "Langsam von schmal nach breit aufziehen und am breitesten Punkt halten.")
        case .sideTriceps: PoseGuide(
            summary: "Zeigt das Hufeisen des Trizeps von der Seite, dazu Brust, Bein und Wade.",
            steps: ["Dreh dich seitlich, deinen besseren Arm zur Kamera.",
                    "Streck den vorderen Arm am Körper nach unten, leicht nach hinten.",
                    "Greif hinter dem Rücken mit der anderen Hand das vordere Handgelenk.",
                    "Drück den vorderen Arm nach unten, um den Trizeps anzuspannen, vorderes Knie beugen, Wade anspannen."],
            tip: "Den Ellbogen ganz durchstrecken. Ein gebeugter Arm versteckt den Trizeps.")
        case .absAndThighs: PoseGuide(
            summary: "Bauch, seitliche Bauchmuskeln und Oberschenkel von vorn.",
            steps: ["Stell dich frontal hin und stell ein Bein nach vorn.",
                    "Leg beide Hände hinter den Kopf, Ellbogen nach außen.",
                    "Komplett ausatmen und den Bauch nach unten einrollen.",
                    "Den vorderen Oberschenkel fest anspannen."],
            tip: "Erst ausatmen, dann anspannen. Der Bauch zeigt sich nur ohne Luft.")
        case .mostMuscular: PoseGuide(
            summary: "Der Crab Most Muscular: Trapez, Brust, Schultern und Arme, alles maximal angespannt.",
            steps: ["Stell dich frontal hin und lehn dich leicht nach vorn.",
                    "Führ die Fäuste vor dem Bauch zusammen, Ellbogen nach außen.",
                    "Brust und Arme zusammenpressen, Trapez hochziehen.",
                    "Gleichzeitig die Beine anspannen."],
            tip: "Kinn oben lassen, damit der Trapez das Gesicht nicht versteckt.")
        case .frontRelaxed: PoseGuide(
            summary: "Die erste Vierteldrehung: Proportionen und Symmetrie, aufrecht stehend.",
            steps: ["Stell dich frontal hin, Fersen nah beieinander.",
                    "Lass die Arme leicht vom Körper weg hängen.",
                    "Lats etwas breit machen, Bauch fest.",
                    "Oberschenkel anspannen, ohne dass es nach Pose aussieht."],
            tip: "Locker heißt nicht schlaff. Alles bleibt angespannt.")
        case .sideRelaxed: PoseGuide(
            summary: "Eine Vierteldrehung zur Seite: Brust, Schulter, Gesäß, Beinbeuger und Waden.",
            steps: ["Dreh dich seitlich zur Kamera.",
                    "Lass die Arme natürlich hängen, den vorderen Arm leicht nach vorn.",
                    "Brust hoch, Bauch fest.",
                    "Beine anspannen, vor allem die vordere Wade."],
            tip: "Dreh den Oberkörper ein wenig zur Kamera, dann sieht man mehr Brust.")
        case .backRelaxed: PoseGuide(
            summary: "Die Vierteldrehung nach hinten: Rückenbreite, Gesäß, Beinbeuger und Waden.",
            steps: ["Dreh der Kamera den Rücken zu, Fersen nah beieinander.",
                    "Lass die Arme leicht vom Körper weg hängen.",
                    "Lats etwas breit machen, ohne die Arme zu heben.",
                    "Beinbeuger und Waden anspannen."],
            tip: "Kopf gerade halten. Ein gesenkter Blick macht den Rücken rund.")
        case .vacuum: PoseGuide(
            summary: "Das klassische Vacuum: eine schmale Taille unter einem breiten Oberkörper.",
            steps: ["Stell dich frontal hin und leg beide Hände hinter den Kopf.",
                    "Atme vollständig aus.",
                    "Zieh den Bauchnabel nach innen und oben Richtung Wirbelsäule und halte.",
                    "Lats breit machen, Brust hoch."],
            tip: "Mit leerem Magen üben und auf 10 bis 15 Sekunden steigern.")
        case .overheadDoubleBiceps: PoseGuide(
            summary: "Ein Double Biceps mit höheren Armen, beliebt im Classic Physique für eine lange, fließende Linie.",
            steps: ["Stell dich frontal hin, ein Fuß leicht vor.",
                    "Heb die Ellbogen über Schulterhöhe.",
                    "Bring die Fäuste über den Kopf und spann den Bizeps an.",
                    "Bauch einziehen und Lats breit machen."],
            tip: "Mit einem Vacuum kombinieren, dann wirkt es klassisch.")
        case .frontSingleBiceps: PoseGuide(
            summary: "Ein Arm angespannt, der andere an der Hüfte: ein Kür-Klassiker, der einen einzelnen Bizeps-Peak zeigt.",
            steps: ["Stell dich frontal oder leicht seitlich hin.",
                    "Heb einen Arm auf Schulterhöhe und spann den Bizeps an.",
                    "Leg die andere Hand an die Hüfte und mach diesen Lat breit.",
                    "Taille fest, Beine anspannen."],
            tip: "Dreh das Handgelenk des angespannten Arms leicht nach außen, dann wird der Bizeps spitzer.")
        case .handsOnHipsMostMuscular: PoseGuide(
            summary: "Ein Most Muscular mit den Händen an der Hüfte: Trapez, Schultern und Brust.",
            steps: ["Stell dich frontal hin und lehn dich leicht nach vorn.",
                    "Setz die Fäuste an die Hüften.",
                    "Roll die Schultern nach vorn und zieh den Trapez hoch.",
                    "Brust zusammenpressen, Beine anspannen."],
            tip: "Drück die Hände in die Hüften, dann wird alles fester.")
        case .arnoldThreeQuarterBack: PoseGuide(
            summary: "Arnold Schwarzeneggers Markenzeichen: ein gedrehter Rücken mit einem angespannten Bizeps über der Schulter.",
            steps: ["Dreh der Kamera den Rücken zu und dreh den Oberkörper dann wieder zu ihr.",
                    "Spann den vorderen Arm wie beim Bizeps an, Ellbogen auf Schulterhöhe.",
                    "Lass den hinteren Arm hängen und leicht nach unten und hinten greifen.",
                    "Schau über die Schulter zur Kamera und spann die vordere Wade an."],
            tip: "Die Drehung macht die Pose. Aus der Taille drehen, nicht aus den Schultern.")
        case .zanePose: PoseGuide(
            summary: "Frank Zanes Markenzeichen: Arme über dem Kopf und ein tiefes Vacuum, ganz Symmetrie und Linien.",
            steps: ["Dreh dich leicht zur Seite, ein Bein nach vorn.",
                    "Heb beide Arme und kreuz die Hände hinter dem Kopf.",
                    "Ausatmen und den Bauch zum Vacuum einziehen.",
                    "Oberkörper etwas zur Kamera drehen, vorderen Oberschenkel anspannen."],
            tip: "Langsam bewegen und stillhalten. Diese Pose lebt von Kontrolle, nicht von Masse.")
        case .victoryPose: PoseGuide(
            summary: "Sergio Olivas Siegerpose: beide Arme über dem Kopf, dazu ein riesiges V.",
            steps: ["Stell dich frontal hin, Füße schulterbreit.",
                    "Heb beide Arme in einem V hoch über den Kopf, Ellbogen leicht gebeugt.",
                    "Fäuste ballen und die Arme anspannen.",
                    "Lats breit machen, Taille fest."],
            tip: "Streck dich so hoch wie möglich. Je höher die Arme, desto breiter wirken die Lats.")
        case .physiqueFront: PoseGuide(
            summary: "Die Men's-Physique-Frontpose: Schultern, Lats und Bauch, locker und athletisch.",
            steps: ["Stell dich frontal hin, einen Fuß leicht zur Seite.",
                    "Leg eine Hand an die Hüfte.",
                    "Lass den anderen Arm leicht vom Körper weg hängen.",
                    "Lats breit, Bauch fest, lächeln."],
            tip: "Es soll mühelos wirken. Die Arme nicht hart anspannen.")
        case .physiqueBack: PoseGuide(
            summary: "Die Men's-Physique-Rückenpose: Lat-Breite und eine schmale Taille von hinten.",
            steps: ["Dreh der Kamera den Rücken zu.",
                    "Leg eine Hand an die Hüfte.",
                    "Lass den anderen Arm leicht vom Körper weg hängen.",
                    "Lats breit machen, Schultern unten."],
            tip: "Breite zeigen, nicht Details. Aufziehen statt zusammenpressen.")
        }
    }
}
