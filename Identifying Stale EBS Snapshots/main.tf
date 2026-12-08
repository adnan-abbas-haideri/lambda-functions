
import boto3
from botocore.exceptions import ClientError


def lambda_handler(event, context):

    ec2 = boto3.client('ec2')

    print("========== LAMBDA EXECUTION STARTED ==========", flush=True)

    # 1. Get all running EC2 instances

    print("\n========== RUNNING EC2 INSTANCES ==========", flush=True)

    instances_response = ec2.describe_instances(
        Filters=[
            {
                'Name': 'instance-state-name',
                'Values': ['running']
            }
        ]
    )

    active_instance_ids = set()

    for reservation in instances_response['Reservations']:
        for instance in reservation['Instances']:

            instance_id = instance['InstanceId']
            active_instance_ids.add(instance_id)

            print("Instance ID:", instance_id, flush=True)

    print("Total Running Instances:", len(active_instance_ids), flush=True)


    # 2. Get all EBS volumes

    print("\n========== EBS VOLUMES ==========", flush=True)

    volumes_response = ec2.describe_volumes()

    for volume in volumes_response['Volumes']:

        print("Volume ID:", volume['VolumeId'], flush=True)
        print("Volume State:", volume['State'], flush=True)
        print("Attachments:", volume['Attachments'], flush=True)

    print("Total Volumes:", len(volumes_response['Volumes']), flush=True)


    # 3. Get all EBS snapshots

    print("\n========== EBS SNAPSHOTS ==========", flush=True)

    response = ec2.describe_snapshots(OwnerIds=['self'])

    print("Total Snapshots:", len(response['Snapshots']), flush=True)


    # 4. Check every snapshot

    for snapshot in response['Snapshots']:

        snapshot_id = snapshot['SnapshotId']
        volume_id = snapshot.get('VolumeId')

        print("\n-----------------------------------", flush=True)
        print("Checking Snapshot:", snapshot_id, flush=True)
        print("Associated Volume ID:", volume_id, flush=True)

        if not volume_id:

            print("Snapshot has no Volume ID.", flush=True)

            ec2.delete_snapshot(SnapshotId=snapshot_id)

            print("Snapshot Deleted:", snapshot_id, flush=True)

            continue


        # 5. Check whether associated volume exists

        try:

            volume_response = ec2.describe_volumes(
                VolumeIds=[volume_id]
            )

            volume = volume_response['Volumes'][0]

            print("Volume Exists:", volume_id, flush=True)
            print("Volume State:", volume['State'], flush=True)
            print("Volume Attachments:", volume['Attachments'], flush=True)

        except ClientError as e:

            error_code = e.response['Error']['Code']

            print("Volume Check Error:", error_code, flush=True)

            if error_code == 'InvalidVolume.NotFound':

                print(
                    "Volume does not exist. Deleting snapshot:",
                    snapshot_id,
                    flush=True
                )

                ec2.delete_snapshot(SnapshotId=snapshot_id)

                print("Snapshot Deleted Successfully:", snapshot_id, flush=True)

            else:
                raise

    print("\n========== LAMBDA EXECUTION COMPLETED ==========", flush=True)

    return {
        'statusCode': 200,
        'body': 'Snapshot checking completed. Check CloudWatch logs.'
    }
